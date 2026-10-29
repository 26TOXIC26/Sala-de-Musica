"""
The app waits for the link of the email (gap G27). Before, the Verify email page asked for a code that
the user had to copy from the email. A user who opened the link of the same email instead got a page
of JSON in the browser, and the app did not know: it stayed on its page for ever.

Now Register gives the app a secret (`wait_token`), the link only verifies the email (and shows a
page, with no login in it), and the app asks `verification-status/` with its secret: it gets the login
once the link was opened.
"""
import re
from datetime import timedelta
from urllib.parse import urlparse

from django.contrib.auth import get_user_model
from django.core import mail
from django.core.cache import cache
from django.test import TestCase, override_settings
from django.utils import timezone
from rest_framework import status
from rest_framework.test import APIClient

from apps.authentication.models import EmailVerificationToken, VerificationWait

User = get_user_model()

# The calls of the account are limited ("too many tries"): these tests count in memory.
MEMORY_CACHE = {'default': {'BACKEND': 'django.core.cache.backends.locmem.LocMemCache'}}

REGISTER = '/api/auth/register/'
LOGIN = '/api/auth/login/'
STATUS = '/api/auth/verification-status/'
PASSWORD = 'Password123!'


@override_settings(CACHES=MEMORY_CACHE)
class WaitForTheLinkTests(TestCase):
    def setUp(self):
        cache.clear()
        self.client = APIClient()

    def register(self, email='maya@42.fr'):
        res = self.client.post(REGISTER, {'email': email, 'password': PASSWORD, 'display_name': 'Maya'})
        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        return res.data['wait_token']

    def link_of_last_email(self):
        """The address of the link in the last email, as the test client wants it (no host)."""
        body = mail.outbox[-1].body
        url = re.search(r'https?://\S+', body).group(0)
        parts = urlparse(url)
        return f'{parts.path}?{parts.query}'

    def open_link(self):
        return self.client.get(self.link_of_last_email())

    def ask(self, wait_token):
        return self.client.post(STATUS, {'wait_token': wait_token})

    # --- Register ------------------------------------------------------------------------------

    def test_register_gives_the_app_a_secret_and_the_email_has_only_the_link(self):
        res = self.client.post(REGISTER, {'email': 'maya@42.fr', 'password': PASSWORD, 'display_name': 'Maya'})

        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        wait = VerificationWait.objects.get(token=res.data['wait_token'])
        self.assertEqual(wait.user.email, 'maya@42.fr')
        self.assertAlmostEqual(wait.expires_at, timezone.now() + timedelta(hours=24), delta=timedelta(minutes=1))

        body = mail.outbox[-1].body
        self.assertIn('/api/auth/verify-email/?token=', body)
        # No code to copy any more: the app has no field for it.
        self.assertNotIn('Token:', body)
        # The secret of the app is never in the email: whoever reads the email must not get the login.
        self.assertNotIn(res.data['wait_token'], body)
        self.assertNotEqual(res.data['wait_token'], EmailVerificationToken.objects.get().token)

    # --- The app asks ---------------------------------------------------------------------------

    def test_while_the_link_is_not_opened_the_answer_is_not_yet(self):
        wait_token = self.register()

        for _ in range(2):  # the app asks again and again
            res = self.ask(wait_token)
            self.assertEqual(res.status_code, status.HTTP_200_OK)
            self.assertEqual(res.data, {'verified': False})

        self.assertTrue(VerificationWait.objects.filter(token=wait_token).exists())

    def test_after_the_link_the_app_gets_the_login_once(self):
        wait_token = self.register()
        self.assertEqual(self.open_link().status_code, status.HTTP_200_OK)

        res = self.ask(wait_token)

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertTrue(res.data['verified'])
        self.assertEqual(res.data['user']['email'], 'maya@42.fr')
        self.assertTrue(res.data['user']['is_email_verified'])
        # The login is a real one: the access token opens `me`, the refresh token makes a new access.
        client = APIClient()
        client.credentials(HTTP_AUTHORIZATION=f"Bearer {res.data['tokens']['access']}")
        self.assertEqual(client.get('/api/auth/me/').data['email'], 'maya@42.fr')
        self.assertEqual(
            APIClient().post('/api/auth/refresh/', {'refresh': res.data['tokens']['refresh']}).status_code,
            status.HTTP_200_OK)
        # The secret is used up.
        self.assertFalse(VerificationWait.objects.filter(token=wait_token).exists())
        again = self.ask(wait_token)
        self.assertEqual(again.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(again.data, {'error': 'Invalid or expired wait token.'})

    def test_the_typed_token_of_the_api_still_verifies_and_the_app_goes_on(self):
        wait_token = self.register()

        res = self.client.post('/api/auth/verify-email/', {'token': EmailVerificationToken.objects.get().token})

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertIn('tokens', res.data)
        self.assertTrue(self.ask(wait_token).data['verified'])

    def test_a_secret_that_is_unknown_or_missing_is_refused(self):
        self.register()

        unknown = self.ask('not-a-secret')
        self.assertEqual(unknown.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(unknown.data, {'error': 'Invalid or expired wait token.'})

        missing = self.client.post(STATUS, {})
        self.assertEqual(missing.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('wait_token', missing.data)

    def test_a_secret_that_is_too_old_is_refused_and_removed(self):
        wait_token = self.register()
        VerificationWait.objects.update(expires_at=timezone.now() - timedelta(seconds=1))
        self.open_link()

        res = self.ask(wait_token)

        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertNotIn('tokens', res.data)
        self.assertFalse(VerificationWait.objects.exists())

    def test_a_secret_only_works_for_its_own_user(self):
        maya = self.register('maya@42.fr')
        self.client.get(self.link_of_last_email())  # Maya opens her link
        sam = self.register('sam@42.fr')

        self.assertEqual(self.ask(sam).data, {'verified': False})
        res = self.ask(maya)
        self.assertEqual(res.data['user']['email'], 'maya@42.fr')

    # --- The link ---------------------------------------------------------------------------------

    def test_the_link_shows_a_page_and_no_login(self):
        self.register()
        token = EmailVerificationToken.objects.get().token

        res = self.open_link()

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertTrue(res['Content-Type'].startswith('text/html'))
        page = res.content.decode()
        self.assertIn('Email verified', page)
        # A browser (or a program that opens every link of an email) gets no login.
        for word in ('access', 'refresh', 'tokens', token):
            self.assertNotIn(word, page)
        self.assertTrue(User.objects.get(email='maya@42.fr').is_email_verified)

    def test_a_link_that_was_used_shows_a_page_with_a_400(self):
        self.register()
        link = self.link_of_last_email()
        self.assertEqual(self.client.get(link).status_code, status.HTTP_200_OK)

        res = self.client.get(link)

        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertTrue(res['Content-Type'].startswith('text/html'))
        self.assertIn('This link does not work', res.content.decode())

    def test_a_wrong_or_missing_token_shows_a_page_with_a_400(self):
        for address in ('/api/auth/verify-email/?token=nope', '/api/auth/verify-email/'):
            res = self.client.get(address)
            self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST, address)
            self.assertIn('This link does not work', res.content.decode(), address)

    def test_a_link_that_is_too_old_says_so_and_verifies_nobody(self):
        self.register()
        EmailVerificationToken.objects.update(expires_at=timezone.now() - timedelta(seconds=1))

        res = self.open_link()

        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('too old', res.content.decode())
        self.assertFalse(User.objects.get(email='maya@42.fr').is_email_verified)

    # --- Log in and Resend ------------------------------------------------------------------------

    def test_log_in_with_an_email_not_verified_gives_a_secret_only_after_the_right_password(self):
        register_secret = self.register()

        wrong = self.client.post(LOGIN, {'email': 'maya@42.fr', 'password': 'Not-the-password1'})
        self.assertEqual(wrong.status_code, status.HTTP_401_UNAUTHORIZED)
        self.assertNotIn('wait_token', wrong.data)
        self.assertEqual(VerificationWait.objects.count(), 1)

        right = self.client.post(LOGIN, {'email': 'maya@42.fr', 'password': PASSWORD})
        self.assertEqual(right.status_code, status.HTTP_403_FORBIDDEN)
        self.assertTrue(right.data['needs_verification'])
        self.assertNotIn('tokens', right.data)
        self.assertNotEqual(right.data['wait_token'], register_secret)

        # With this secret a phone that logs in later waits for the link too.
        self.open_link()
        self.assertTrue(self.ask(right.data['wait_token']).data['verified'])

    def test_a_verified_user_gets_no_secret_when_logging_in(self):
        User.objects.create_user(email='ok@42.fr', password=PASSWORD, display_name='Ok', is_email_verified=True)

        res = self.client.post(LOGIN, {'email': 'ok@42.fr', 'password': PASSWORD})

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertNotIn('wait_token', res.data)
        self.assertFalse(VerificationWait.objects.exists())

    def test_resend_keeps_the_secret_so_the_new_link_works_for_the_same_app(self):
        wait_token = self.register()

        res = self.client.post('/api/auth/resend-verification/', {'email': 'maya@42.fr'})
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(len(mail.outbox), 2)
        self.open_link()  # the link of the new email

        self.assertTrue(self.ask(wait_token).data['verified'])

    def test_the_old_secrets_of_a_user_are_removed_when_a_new_one_is_made(self):
        self.register()
        VerificationWait.objects.update(expires_at=timezone.now() - timedelta(hours=1))

        self.client.post(LOGIN, {'email': 'maya@42.fr', 'password': PASSWORD})

        self.assertEqual(VerificationWait.objects.count(), 1)
        self.assertFalse(VerificationWait.objects.get().is_expired())

    # --- Too many calls ---------------------------------------------------------------------------

    def test_the_status_call_takes_120_calls_a_minute(self):
        wait_token = self.register()

        codes = [self.ask(wait_token).status_code for _ in range(121)]

        self.assertEqual(codes, [status.HTTP_200_OK] * 120 + [status.HTTP_429_TOO_MANY_REQUESTS])
