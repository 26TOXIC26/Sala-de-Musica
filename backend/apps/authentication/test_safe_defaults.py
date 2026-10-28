"""
Safe defaults (mini phase 6.8, gaps G7 and C6): the keys and passwords come only from .env,
DEBUG is off by default, the dev login tokens work only in DEBUG, and a real Google token must
be made for our own client ID.
"""
from unittest import mock

import requests
from django.core.exceptions import ImproperlyConfigured
from django.test import SimpleTestCase, TestCase, override_settings
from rest_framework.test import APIClient

from apps.authentication import services
from core import env_checks

from apps.authentication.test_auth import MEMORY_CACHE

GOOD_KEY = 'k' * 50
CLIENT_ID = '1234-web.apps.googleusercontent.com'


class DebugTests(SimpleTestCase):
    def test_debug_is_off_without_a_value(self):
        self.assertFalse(env_checks.debug({}))

    def test_debug_is_on_only_with_exactly_true(self):
        self.assertTrue(env_checks.debug({'DEBUG': 'True'}))
        self.assertTrue(env_checks.debug({'DEBUG': ' True '}))
        for value in ('False', 'true', '1', 'yes', ''):
            self.assertFalse(env_checks.debug({'DEBUG': value}), value)


class SecretKeyTests(SimpleTestCase):
    def test_a_missing_key_stops_the_backend_in_every_mode(self):
        for is_debug in (True, False):
            with self.assertRaisesMessage(ImproperlyConfigured, 'SECRET_KEY is missing'):
                env_checks.secret_key({}, is_debug)
            with self.assertRaises(ImproperlyConfigured):
                env_checks.secret_key({'SECRET_KEY': '   '}, is_debug)

    def test_without_debug_the_example_texts_are_refused(self):
        for text in env_checks.NOT_SECRETS:
            with self.assertRaisesMessage(ImproperlyConfigured, 'example text or too short'):
                env_checks.secret_key({'SECRET_KEY': text}, False)

    def test_without_debug_a_key_needs_32_characters(self):
        with self.assertRaises(ImproperlyConfigured):
            env_checks.secret_key({'SECRET_KEY': 'k' * 31}, False)
        self.assertEqual(env_checks.secret_key({'SECRET_KEY': 'k' * 32}, False), 'k' * 32)

    def test_a_long_random_key_is_used(self):
        self.assertEqual(env_checks.secret_key({'SECRET_KEY': GOOD_KEY}, False), GOOD_KEY)

    def test_in_debug_the_example_text_still_works_on_your_computer(self):
        text = 'change-me-to-a-long-random-text'
        self.assertEqual(env_checks.secret_key({'SECRET_KEY': text}, True), text)

    def test_the_old_default_text_is_gone_from_the_settings(self):
        from django.conf import settings
        self.assertNotIn(settings.SECRET_KEY, env_checks.NOT_SECRETS)


class HostsAndCorsTests(SimpleTestCase):
    def test_allowed_hosts_from_env(self):
        self.assertEqual(
            env_checks.allowed_hosts({'ALLOWED_HOSTS': 'a.com, b.com,,'}, False), ['a.com', 'b.com'])

    def test_allowed_hosts_without_env(self):
        self.assertEqual(env_checks.allowed_hosts({}, True), ['*'])
        self.assertEqual(env_checks.allowed_hosts({}, False), ['localhost', '127.0.0.1'])

    def test_cors_is_open_in_debug_and_closed_otherwise(self):
        self.assertTrue(env_checks.cors_allow_all({}, True))
        self.assertFalse(env_checks.cors_allow_all({}, False))
        self.assertTrue(env_checks.cors_allow_all({'CORS_ALLOW_ALL_ORIGINS': 'True'}, False))
        self.assertFalse(env_checks.cors_allow_all({'CORS_ALLOW_ALL_ORIGINS': 'False'}, True))

    def test_names_with_commas(self):
        self.assertEqual(env_checks.names({'X': ' a ,b,, c '}, 'X'), ['a', 'b', 'c'])
        self.assertEqual(env_checks.names({}, 'X'), [])


class DatabasePasswordTests(SimpleTestCase):
    def test_the_password_comes_from_env(self):
        self.assertEqual(env_checks.db_password({'DB_PASSWORD': 'secret'}, False), 'secret')

    def test_no_password_stops_the_backend(self):
        with self.assertRaisesMessage(ImproperlyConfigured, 'DB_PASSWORD is missing'):
            env_checks.db_password({}, False)
        with self.assertRaises(ImproperlyConfigured):
            env_checks.db_password({'DB_PASSWORD': ''}, False)

    def test_sqlite_needs_no_password(self):
        self.assertEqual(env_checks.db_password({}, True), '')


def _tokeninfo(status=200, **fields):
    data = {
        'aud': CLIENT_ID,
        'iss': 'https://accounts.google.com',
        'email_verified': 'true',
        'sub': 'google-123',
        'email': 'maya@gmail.com',
        'name': 'Maya Lin',
        'picture': 'https://example.com/maya.png',
    }
    data.update(fields)
    answer = mock.Mock(status_code=status)
    answer.json.return_value = data
    return answer


@override_settings(GOOGLE_CLIENT_IDS=[CLIENT_ID], DEBUG=False)
class GoogleTokenTests(SimpleTestCase):
    def test_a_token_made_for_our_client_id_is_accepted(self):
        with mock.patch.object(services.requests, 'get', return_value=_tokeninfo()) as get:
            profile = services.verify_google_token('real-token')

        self.assertEqual(profile['provider_user_id'], 'google-123')
        self.assertEqual(profile['email'], 'maya@gmail.com')
        self.assertIn('real-token', get.call_args.args[0])

    def test_the_old_issuer_spelling_is_accepted_too(self):
        with mock.patch.object(services.requests, 'get', return_value=_tokeninfo(iss='accounts.google.com')):
            self.assertIsNotNone(services.verify_google_token('real-token'))

    def test_a_token_made_for_another_app_is_refused(self):
        with mock.patch.object(services.requests, 'get', return_value=_tokeninfo(aud='other-app.apps.googleusercontent.com')):
            self.assertIsNone(services.verify_google_token('real-token'))

    def test_a_token_not_signed_by_google_is_refused(self):
        with mock.patch.object(services.requests, 'get', return_value=_tokeninfo(iss='https://evil.example.com')):
            self.assertIsNone(services.verify_google_token('real-token'))

    def test_an_email_that_google_did_not_check_is_refused(self):
        for value in ('false', False, None):
            with mock.patch.object(services.requests, 'get', return_value=_tokeninfo(email_verified=value)):
                self.assertIsNone(services.verify_google_token('real-token'), value)

    def test_a_boolean_true_email_verified_is_accepted(self):
        with mock.patch.object(services.requests, 'get', return_value=_tokeninfo(email_verified=True)):
            self.assertIsNotNone(services.verify_google_token('real-token'))

    def test_a_token_that_google_refuses_is_refused(self):
        with mock.patch.object(services.requests, 'get', return_value=_tokeninfo(status=400)):
            self.assertIsNone(services.verify_google_token('real-token'))

    def test_google_cannot_be_reached_the_token_is_refused(self):
        with mock.patch.object(services.requests, 'get', side_effect=requests.ConnectionError()):
            self.assertIsNone(services.verify_google_token('real-token'))

    def test_one_of_several_client_ids(self):
        with self.settings(GOOGLE_CLIENT_IDS=['android-id', CLIENT_ID]):
            with mock.patch.object(services.requests, 'get', return_value=_tokeninfo()):
                self.assertIsNotNone(services.verify_google_token('real-token'))

    @override_settings(GOOGLE_CLIENT_IDS=[])
    def test_without_a_client_id_a_real_token_is_refused_without_asking_google(self):
        with mock.patch.object(services.requests, 'get') as get:
            self.assertIsNone(services.verify_google_token('real-token'))
        get.assert_not_called()

    def test_the_dev_token_is_refused_without_debug(self):
        with mock.patch.object(services.requests, 'get', return_value=_tokeninfo(status=400)):
            self.assertIsNone(services.verify_google_token('dev-google-token:someone@42.fr'))

    @override_settings(DEBUG=True)
    def test_the_dev_token_works_in_debug(self):
        profile = services.verify_google_token('dev-google-token:someone@42.fr')
        self.assertEqual(profile['email'], 'someone@42.fr')


@override_settings(DEBUG=False)
class FacebookTokenTests(SimpleTestCase):
    def test_a_real_facebook_token_is_refused_without_asking_facebook(self):
        with mock.patch.object(services.requests, 'get') as get:
            self.assertIsNone(services.verify_facebook_token('real-facebook-token'))
        get.assert_not_called()

    def test_the_dev_token_is_refused_without_debug(self):
        self.assertIsNone(services.verify_facebook_token('dev-facebook-token:someone@42.fr'))

    @override_settings(DEBUG=True)
    def test_the_dev_token_works_in_debug(self):
        self.assertEqual(
            services.verify_facebook_token('dev-facebook-token:someone@42.fr')['email'], 'someone@42.fr')


@override_settings(CACHES=MEMORY_CACHE, DEBUG=False, GOOGLE_CLIENT_IDS=[])
class SocialLoginWithoutDebugTests(TestCase):
    """The API refuses the dev token when DEBUG is off (the plan: 'the dev token is refused')."""

    def setUp(self):
        self.client = APIClient()

    def test_the_dev_google_token_is_refused(self):
        response = self.client.post(
            '/api/auth/social/', {'provider': 'google', 'token': 'dev-google-token:intruder@42.fr'}, format='json')

        self.assertEqual(response.status_code, 400)
        self.assertEqual(response.json(), {'error': 'Failed to verify google token.'})

    def test_the_dev_facebook_token_is_refused(self):
        response = self.client.post(
            '/api/auth/social/', {'provider': 'facebook', 'token': 'dev-facebook-token:intruder@42.fr'}, format='json')

        self.assertEqual(response.status_code, 400)

    @override_settings(DEBUG=True)
    def test_in_debug_the_dev_google_token_logs_in(self):
        response = self.client.post(
            '/api/auth/social/', {'provider': 'google', 'token': 'dev-google-token:dev@42.fr'}, format='json')

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()['user']['email'], 'dev@42.fr')


class OldWebPlayerTests(TestCase):
    def test_the_old_web_player_page_is_gone(self):
        # Gap C2: `backend/player.html`, a test page of the first version that nothing used (it had the
        # demo password of Alice inside), was served at /player/. The page and its address are gone.
        self.assertEqual(APIClient().get('/player/').status_code, 404)
