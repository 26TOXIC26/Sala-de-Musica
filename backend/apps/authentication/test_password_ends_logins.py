"""
A new password ends every login of the user (gap G19). Before, every refresh token made before a
change of the password kept working (a stolen login or a lost phone stayed logged in), and
`change-password` took tries without a limit.
"""
from datetime import timedelta

from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.test import TestCase, override_settings
from django.utils import timezone
from rest_framework import status
from rest_framework.test import APIClient

from apps.authentication.models import PasswordResetToken

User = get_user_model()

# The calls of the account are limited ("too many tries"): these tests count in memory.
MEMORY_CACHE = {'default': {'BACKEND': 'django.core.cache.backends.locmem.LocMemCache'}}

REFRESH = '/api/auth/refresh/'


@override_settings(CACHES=MEMORY_CACHE)
class NewPasswordEndsEveryLoginTests(TestCase):
    def setUp(self):
        cache.clear()
        self.user = User.objects.create_user(email='maya@42.fr', password='Password123!', display_name='Maya',
                                             is_email_verified=True)

    def log_in(self):
        return APIClient().post('/api/auth/login/', {'email': 'maya@42.fr', 'password': 'Password123!'}).data['tokens']

    def refresh_works(self, refresh):
        return APIClient().post(REFRESH, {'refresh': refresh}).status_code == status.HTTP_200_OK

    def change(self, tokens, old='Password123!'):
        client = APIClient()
        client.credentials(HTTP_AUTHORIZATION=f"Bearer {tokens['access']}")
        return client.post('/api/auth/change-password/', {'old_password': old, 'new_password': 'NewPassword456!'})

    def test_a_change_ends_every_login_and_gives_this_phone_a_new_one(self):
        phone, laptop = self.log_in(), self.log_in()

        res = self.change(phone)

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['message'], 'Password has been successfully updated.')
        self.assertEqual(res.data['user']['email'], 'maya@42.fr')
        self.assertFalse(self.refresh_works(laptop['refresh']))
        self.assertFalse(self.refresh_works(phone['refresh']))
        self.assertTrue(self.refresh_works(res.data['tokens']['refresh']))

    def test_a_login_that_was_refreshed_before_ends_too(self):
        # A refresh makes a new refresh token: SimpleJWT records it, so it is not missed.
        laptop = self.log_in()
        refreshed = APIClient().post(REFRESH, {'refresh': laptop['refresh']}).data['refresh']

        self.change(self.log_in())

        self.assertFalse(self.refresh_works(refreshed))

    def test_a_wrong_current_password_ends_nothing(self):
        phone, laptop = self.log_in(), self.log_in()

        res = self.change(phone, old='not-the-password')

        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertTrue(self.refresh_works(laptop['refresh']))
        self.assertTrue(self.refresh_works(phone['refresh']))

    def test_a_reset_with_the_code_of_the_email_ends_every_login(self):
        phone = self.log_in()
        PasswordResetToken.objects.create(user=self.user, token='a-code', expires_at=timezone.now() + timedelta(hours=1))

        res = APIClient().post('/api/auth/reset-password/', {'token': 'a-code', 'new_password': 'NewPassword456!'})

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertFalse(self.refresh_works(phone['refresh']))

    def test_change_password_takes_5_tries_a_minute(self):
        phone = self.log_in()

        codes = [self.change(phone, old='wrong-password').status_code for _ in range(6)]

        self.assertEqual(codes, [status.HTTP_400_BAD_REQUEST] * 5 + [status.HTTP_429_TOO_MANY_REQUESTS])
