import time
from unittest import mock

from django.core import mail
from django.core.cache import cache
from django.test import TestCase, override_settings
from django.contrib.auth import get_user_model
from rest_framework import status
from rest_framework.test import APIClient
from rest_framework.throttling import SimpleRateThrottle

User = get_user_model()

# The limit counts the calls in the cache. These tests count in memory (not in the
# Redis of the running backend) and every test starts with empty counts.
MEMORY_CACHE = {'default': {'BACKEND': 'django.core.cache.backends.locmem.LocMemCache'}}

LOGIN = '/api/auth/login/'
REGISTER = '/api/auth/register/'
FORGOT_PASSWORD = '/api/auth/forgot-password/'
RESEND_VERIFICATION = '/api/auth/resend-verification/'


def register_body(n):
    return {'email': f'new{n}@42.fr', 'password': 'SecurePassword123!', 'display_name': f'New {n}'}


# The limited calls (gap G6): a name, the address, how many calls a minute are
# allowed (the numbers of `REST_FRAMEWORK` in settings.py), and a body that the
# backend understands for the n-th call.
LIMITED_CALLS = [
    ('login', LOGIN, 5, lambda n: {'email': 'maya@42.fr', 'password': 'wrong-password'}),
    ('register', REGISTER, 5, register_body),
    ('forgot-password', FORGOT_PASSWORD, 3, lambda n: {'email': 'maya@42.fr'}),
    ('resend-verification', RESEND_VERIFICATION, 3, lambda n: {'email': 'maya@42.fr'}),
]


def after(seconds):
    """Pretends that `seconds` have passed (the limit reads the clock of DRF)."""
    return mock.patch.object(SimpleRateThrottle, 'timer', return_value=time.time() + seconds)


@override_settings(CACHES=MEMORY_CACHE)
class TooManyTriesTests(TestCase):
    def setUp(self):
        cache.clear()
        self.client = APIClient()
        self.user = User.objects.create_user(
            email='maya@42.fr',
            password='Password123!',
            display_name='Maya',
            is_email_verified=True
        )

    def login(self, password='Password123!', **extra):
        return self.client.post(LOGIN, {'email': 'maya@42.fr', 'password': password}, **extra)

    def test_after_5_wrong_logins_even_the_right_password_is_refused(self):
        for _ in range(5):
            res = self.login(password='wrong-password')
            self.assertEqual(res.status_code, status.HTTP_401_UNAUTHORIZED)

        res = self.login()
        self.assertEqual(res.status_code, status.HTTP_429_TOO_MANY_REQUESTS)
        self.assertNotIn('tokens', res.data)

    def test_all_the_calls_count_the_right_ones_too(self):
        for _ in range(5):
            res = self.login()
            self.assertEqual(res.status_code, status.HTTP_200_OK)

        res = self.login()
        self.assertEqual(res.status_code, status.HTTP_429_TOO_MANY_REQUESTS)

    def test_each_limited_call_refuses_the_call_after_its_limit(self):
        for name, url, limit, body in LIMITED_CALLS:
            with self.subTest(name):
                cache.clear()
                for n in range(limit):
                    res = self.client.post(url, body(n))
                    self.assertNotEqual(res.status_code, status.HTTP_429_TOO_MANY_REQUESTS, f'call {n + 1}')

                res = self.client.post(url, body(limit))
                self.assertEqual(res.status_code, status.HTTP_429_TOO_MANY_REQUESTS)

    def test_the_answer_says_how_long_to_wait(self):
        for _ in range(5):
            self.login(password='wrong-password')

        res = self.login()
        self.assertEqual(res.status_code, status.HTTP_429_TOO_MANY_REQUESTS)
        self.assertIn('throttled', res.data['detail'])
        # At most a minute: the window of the limit.
        self.assertTrue(1 <= int(res['Retry-After']) <= 60)

    def test_a_refused_call_does_nothing(self):
        # register: no account is made
        for n in range(5):
            self.client.post(REGISTER, register_body(n))
        res = self.client.post(REGISTER, register_body(5))
        self.assertEqual(res.status_code, status.HTTP_429_TOO_MANY_REQUESTS)
        self.assertFalse(User.objects.filter(email='new5@42.fr').exists())

        # forgot-password: no email is sent
        mail.outbox.clear()
        for _ in range(3):
            self.client.post(FORGOT_PASSWORD, {'email': 'maya@42.fr'})
        self.assertEqual(len(mail.outbox), 3)
        res = self.client.post(FORGOT_PASSWORD, {'email': 'maya@42.fr'})
        self.assertEqual(res.status_code, status.HTTP_429_TOO_MANY_REQUESTS)
        self.assertEqual(len(mail.outbox), 3)

    def test_after_a_minute_the_user_can_try_again(self):
        for _ in range(5):
            self.login(password='wrong-password')
        self.assertEqual(self.login().status_code, status.HTTP_429_TOO_MANY_REQUESTS)

        with after(30):
            self.assertEqual(self.login().status_code, status.HTTP_429_TOO_MANY_REQUESTS)
        with after(61):
            res = self.login()
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertIn('tokens', res.data)

    def test_each_call_has_its_own_count(self):
        for _ in range(5):
            self.login(password='wrong-password')
        self.assertEqual(self.login().status_code, status.HTTP_429_TOO_MANY_REQUESTS)

        res = self.client.post(REGISTER, register_body(0))
        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        res = self.client.post(FORGOT_PASSWORD, {'email': 'maya@42.fr'})
        self.assertEqual(res.status_code, status.HTTP_200_OK)

    def test_each_address_has_its_own_count(self):
        for _ in range(5):
            self.login(password='wrong-password', REMOTE_ADDR='10.0.0.1')
        res = self.login(REMOTE_ADDR='10.0.0.1')
        self.assertEqual(res.status_code, status.HTTP_429_TOO_MANY_REQUESTS)

        res = self.login(REMOTE_ADDR='10.0.0.2')
        self.assertEqual(res.status_code, status.HTTP_200_OK)

    def test_a_fake_forwarded_address_does_not_dodge_the_limit(self):
        # Nothing stands in front of the backend, so the header can only be a lie.
        for n in range(5):
            self.login(password='wrong-password', HTTP_X_FORWARDED_FOR=f'203.0.113.{n}')

        res = self.login(HTTP_X_FORWARDED_FOR='203.0.113.99')
        self.assertEqual(res.status_code, status.HTTP_429_TOO_MANY_REQUESTS)

    def test_the_other_calls_are_not_limited(self):
        for _ in range(20):
            res = self.client.post('/api/auth/verify-email/', {'token': 'dummy'})
            self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
            res = self.client.post('/api/auth/reset-password/', {'token': 'dummy', 'new_password': 'SecurePassword123!'})
            self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
