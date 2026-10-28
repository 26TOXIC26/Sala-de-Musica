"""
When the mail server cannot be reached (gap G17). Before, Register answered 500 but kept the account,
so the next try said that the email was taken; Forgot password and Resend answered 500 too.
"""
from datetime import timedelta
from unittest.mock import patch

from django.conf import settings
from django.contrib.auth import get_user_model
from django.core import mail
from django.core.cache import cache
from django.test import TestCase, override_settings
from django.utils import timezone
from rest_framework import status
from rest_framework.test import APIClient

from apps.authentication.models import EmailVerificationToken, PasswordResetToken

User = get_user_model()

# The calls of the account are limited ("too many tries"): these tests count in memory.
MEMORY_CACHE = {'default': {'BACKEND': 'django.core.cache.backends.locmem.LocMemCache'}}

# What sending gives when the mail server is off.
MAIL_SERVER_OFF = ConnectionRefusedError(111, 'Connection refused')
SENTENCE = {'error': 'The email could not be sent. Try again in a moment.'}
NEW_USER = {'email': 'maya@42.fr', 'password': 'Password123!', 'display_name': 'Maya'}


def mail_server_off():
    return patch('apps.authentication.services.send_mail', side_effect=MAIL_SERVER_OFF)


@override_settings(CACHES=MEMORY_CACHE)
class MailServerDownTests(TestCase):
    def setUp(self):
        cache.clear()
        self.client = APIClient()

    def test_register_keeps_no_account_when_the_email_cannot_be_sent(self):
        with mail_server_off():
            res = self.client.post('/api/auth/register/', NEW_USER)

        self.assertEqual(res.status_code, status.HTTP_503_SERVICE_UNAVAILABLE)
        self.assertEqual(res.data, SENTENCE)
        self.assertFalse(User.objects.filter(email='maya@42.fr').exists())
        self.assertEqual(EmailVerificationToken.objects.count(), 0)

    def test_when_the_mail_server_is_back_the_same_email_registers(self):
        with mail_server_off():
            self.client.post('/api/auth/register/', NEW_USER)

        res = self.client.post('/api/auth/register/', NEW_USER)

        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        self.assertEqual([message.to for message in mail.outbox], [['maya@42.fr']])

    def test_resend_keeps_the_old_link_when_the_new_email_cannot_be_sent(self):
        user = User.objects.create_user(email='maya@42.fr', password='Password123!', display_name='Maya')
        EmailVerificationToken.objects.create(user=user, token='the-old-link',
                                              expires_at=timezone.now() + timedelta(hours=24))

        with mail_server_off():
            res = self.client.post('/api/auth/resend-verification/', {'email': 'maya@42.fr'})

        self.assertEqual(res.status_code, status.HTTP_503_SERVICE_UNAVAILABLE)
        self.assertEqual(res.data, SENTENCE)
        self.assertEqual(list(EmailVerificationToken.objects.values_list('token', flat=True)), ['the-old-link'])

    def test_forgot_password_says_that_the_email_could_not_be_sent(self):
        User.objects.create_user(email='maya@42.fr', password='Password123!', display_name='Maya',
                                 is_email_verified=True)

        with mail_server_off():
            res = self.client.post('/api/auth/forgot-password/', {'email': 'maya@42.fr'})

        self.assertEqual(res.status_code, status.HTTP_503_SERVICE_UNAVAILABLE)
        self.assertEqual(res.data, SENTENCE)
        self.assertEqual(PasswordResetToken.objects.count(), 0)

    def test_the_mail_server_has_10_seconds_to_answer(self):
        self.assertEqual(settings.EMAIL_TIMEOUT, 10)
