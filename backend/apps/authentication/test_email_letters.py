"""
An email is the same whatever its capital letters (gap G18). Before, `Alice@42.fr` made a second
account next to `alice@42.fr`, `alice@42.FR` crashed (500), and Log in found an account only with
the same letters.
"""
from unittest.mock import patch

from django.contrib.auth import get_user_model
from django.core import mail
from django.core.cache import cache
from django.test import TestCase, override_settings
from rest_framework import status
from rest_framework.test import APIClient

User = get_user_model()

# The calls of the account are limited ("too many tries"): these tests count in memory.
MEMORY_CACHE = {'default': {'BACKEND': 'django.core.cache.backends.locmem.LocMemCache'}}

REGISTER = '/api/auth/register/'
LOGIN = '/api/auth/login/'


@override_settings(CACHES=MEMORY_CACHE)
class EmailLettersTests(TestCase):
    def setUp(self):
        cache.clear()
        self.client = APIClient()
        self.alice = User.objects.create_user(
            email='alice@42.fr', password='Password123!', display_name='Alice', is_email_verified=True,
        )

    def register(self, email):
        return self.client.post(REGISTER, {'email': email, 'password': 'Password123!', 'display_name': 'New'})

    def test_register_keeps_the_email_in_lower_case(self):
        res = self.register('Maya@Studio.CC')

        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        self.assertEqual(res.data['user']['email'], 'maya@studio.cc')
        self.assertTrue(User.objects.filter(email='maya@studio.cc').exists())

    def test_an_email_that_only_differs_by_capitals_is_taken(self):
        for email in ('Alice@42.fr', 'alice@42.FR', 'ALICE@42.FR'):
            res = self.register(email)
            self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST, email)
            self.assertEqual(res.data['email'], ['user with this email already exists.'], email)
        self.assertEqual(User.objects.count(), 1)

    def test_log_in_works_whatever_the_capitals(self):
        res = self.client.post(LOGIN, {'email': 'ALICE@42.Fr', 'password': 'Password123!'})

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['user']['id'], str(self.alice.id))

    def test_an_old_account_with_capitals_still_logs_in(self):
        # Made before the fix, with capitals in the database.
        old = User(email='Old.Friend@42.fr', display_name='Old', is_email_verified=True)
        old.set_password('Password123!')
        old.save()

        res = self.client.post(LOGIN, {'email': 'old.friend@42.fr', 'password': 'Password123!'})

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['user']['id'], str(old.id))

    def test_forgot_password_and_resend_find_the_account_whatever_the_capitals(self):
        User.objects.create_user(email='bob@42.fr', password='Password123!', display_name='Bob')

        forgot = self.client.post('/api/auth/forgot-password/', {'email': 'ALICE@42.fr'})
        resend = self.client.post('/api/auth/resend-verification/', {'email': 'Bob@42.FR'})

        self.assertEqual((forgot.status_code, resend.status_code), (status.HTTP_200_OK, status.HTTP_200_OK))
        self.assertEqual(sorted(message.to[0] for message in mail.outbox), ['alice@42.fr', 'bob@42.fr'])

    def test_google_finds_the_account_whatever_the_capitals(self):
        profile = {'provider_user_id': 'google-1', 'email': 'Alice@42.FR', 'name': 'Alice'}
        with patch('apps.authentication.views.verify_google_token', return_value=profile):
            res = self.client.post('/api/auth/social/', {'provider': 'google', 'token': 'a-token'})

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['user']['id'], str(self.alice.id))
        self.assertEqual(User.objects.count(), 1)

    def test_a_new_google_account_is_kept_in_lower_case(self):
        profile = {'provider_user_id': 'google-2', 'email': 'New.Person@Gmail.com', 'name': 'New'}
        with patch('apps.authentication.views.verify_google_token', return_value=profile):
            res = self.client.post('/api/auth/social/', {'provider': 'google', 'token': 'a-token'})

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['user']['email'], 'new.person@gmail.com')

    def test_two_old_accounts_that_differ_by_capitals_the_oldest_one_wins(self):
        # Both made before the fix. The newer one has the smaller id, so only the date can choose.
        older = User(id='ffffffff-ffff-4fff-bfff-ffffffffffff', email='Twin@42.fr', display_name='Older',
                     is_email_verified=True, date_joined='2026-01-01T00:00:00Z')
        newer = User(id='00000000-0000-4000-8000-000000000000', email='twin@42.fr', display_name='Newer',
                     is_email_verified=True, date_joined='2026-06-01T00:00:00Z')
        for user in (older, newer):
            user.set_password('Password123!')
            user.save()

        res = self.client.post(LOGIN, {'email': 'TWIN@42.FR', 'password': 'Password123!'})

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['user']['id'], str(older.id))
