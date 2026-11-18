from unittest.mock import patch

from django.core.cache import cache
from django.db import connection
from django.test import TestCase, override_settings
from django.test.utils import CaptureQueriesContext
from django.contrib.auth import get_user_model
from rest_framework import status
from rest_framework.test import APIClient

from apps.authentication.models import SocialAccount

User = get_user_model()

# The login is limited ("too many tries"). These tests count in memory (not in the
# Redis of the running backend) and every test starts with empty counts.
MEMORY_CACHE = {'default': {'BACKEND': 'django.core.cache.backends.locmem.LocMemCache'}}

ME = '/api/auth/me/'
SOCIAL = '/api/auth/social/'
LOGIN = '/api/auth/login/'


def make_user(email):
    return User.objects.create_user(
        email=email,
        password='Password123!',
        display_name=email.split('@')[0],
        is_email_verified=True,
    )


def link(user, provider, provider_user_id):
    return SocialAccount.objects.create(user=user, provider=provider, provider_user_id=provider_user_id)


# Gap G16: `GET auth/me/` says which social accounts are linked, so that the
# Settings page of the phone can show "Linked".
@override_settings(CACHES=MEMORY_CACHE)
class LinkedProvidersTests(TestCase):
    def setUp(self):
        cache.clear()
        self.client = APIClient()
        self.alice = make_user('alice-g16@42.fr')

    def me(self, user=None):
        self.client.force_authenticate(user or self.alice)
        res = self.client.get(ME)
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        return res.data

    def test_a_user_with_no_social_account_has_an_empty_list(self):
        self.assertEqual(self.me()['linked_providers'], [])

    def test_a_linked_google_account_is_listed(self):
        link(self.alice, 'google', 'google-1')
        self.assertEqual(self.me()['linked_providers'], ['google'])

    def test_every_provider_is_listed_once_in_alphabetical_order(self):
        # Two Google accounts and one Facebook account: two names, not three.
        link(self.alice, 'google', 'google-1')
        link(self.alice, 'google', 'google-2')
        link(self.alice, 'facebook', 'facebook-1')
        self.assertEqual(self.me()['linked_providers'], ['facebook', 'google'])

    def test_the_accounts_of_another_user_are_not_listed(self):
        bob = make_user('bob-g16@42.fr')
        link(bob, 'google', 'google-of-bob')
        self.assertEqual(self.me()['linked_providers'], [])
        self.assertEqual(self.me(bob)['linked_providers'], ['google'])

    def test_the_other_fields_of_the_user_are_still_there(self):
        link(self.alice, 'google', 'google-1')
        data = self.me()
        self.assertEqual(data['email'], 'alice-g16@42.fr')
        self.assertEqual(data['display_name'], 'alice-g16')
        self.assertTrue(data['is_email_verified'])
        self.assertEqual(
            sorted(data.keys()),
            ['avatar_url', 'display_name', 'email', 'id', 'is_email_verified', 'linked_accounts',
             'linked_providers'],
        )

    def test_me_still_needs_a_login(self):
        link(self.alice, 'google', 'google-1')
        res = APIClient().get(ME)
        self.assertEqual(res.status_code, status.HTTP_401_UNAUTHORIZED)
        self.assertNotIn('linked_providers', res.data)

    def test_linking_with_the_social_call_shows_the_new_list_at_once(self):
        # The phone links Google with `POST auth/social/` and a Bearer token. The
        # answer already carries the new list, and `auth/me/` says the same.
        profile = {'provider_user_id': 'google-link-1', 'email': 'someone@gmail.com', 'name': 'G', 'picture': None}
        self.client.force_authenticate(self.alice)
        with patch('apps.authentication.views.verify_google_token', return_value=profile):
            res = self.client.post(SOCIAL, {'provider': 'google', 'token': 'valid-fake-token'})
            self.assertEqual(res.status_code, status.HTTP_200_OK)
            self.assertEqual(res.data['user']['linked_providers'], ['google'])
            self.assertEqual(self.me()['linked_providers'], ['google'])

            # A second link of the same account changes nothing, and still says so.
            again = self.client.post(SOCIAL, {'provider': 'google', 'token': 'valid-fake-token'})
            self.assertEqual(again.status_code, status.HTTP_200_OK)
            self.assertEqual(again.data['user']['linked_providers'], ['google'])

    def test_logging_in_with_google_for_the_first_time_lists_google(self):
        profile = {'provider_user_id': 'google-first-1', 'email': 'newcomer@gmail.com', 'name': 'N', 'picture': None}
        with patch('apps.authentication.views.verify_google_token', return_value=profile):
            res = APIClient().post(SOCIAL, {'provider': 'google', 'token': 'valid-fake-token'})
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['user']['linked_providers'], ['google'])

    def test_the_login_answer_carries_the_list_too(self):
        link(self.alice, 'google', 'google-1')
        res = APIClient().post(LOGIN, {'email': 'alice-g16@42.fr', 'password': 'Password123!'})
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['user']['linked_providers'], ['google'])

    def test_the_list_costs_one_query(self):
        link(self.alice, 'google', 'google-1')
        self.client.force_authenticate(self.alice)
        with CaptureQueriesContext(connection) as queries:
            self.client.get(ME)
        # (The log of calls writes a row too: only the social accounts count here.)
        asked = [q['sql'] for q in queries if 'authentication_socialaccount' in q['sql']]
        self.assertEqual(len(asked), 1)



@override_settings(CACHES=MEMORY_CACHE)
class LinkedAccountEmailTests(TestCase):
    """
    The email of each linked social account (2026-11-18): the Settings page of the phone writes it under
    *Linked*. It is the email of the Google account itself, which can be another one than the email of the
    user, so the backend keeps it (`SocialAccount.email`) and gives it in `linked_accounts`.
    """

    def setUp(self):
        cache.clear()
        self.client = APIClient()
        self.alice = make_user('alice-emails@42.fr')

    def google(self, email, provider_user_id='google-emails-1', client=None):
        profile = {'provider_user_id': provider_user_id, 'email': email, 'name': 'G', 'picture': None}
        with patch('apps.authentication.views.verify_google_token', return_value=profile):
            return (client or self.client).post(SOCIAL, {'provider': 'google', 'token': 'valid-fake-token'})

    def me(self):
        self.client.force_authenticate(self.alice)
        return self.client.get(ME).data

    def test_a_linked_google_account_keeps_its_own_email(self):
        self.client.force_authenticate(self.alice)

        res = self.google('alice.music@gmail.com')

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        accounts = [{'provider': 'google', 'email': 'alice.music@gmail.com'}]
        self.assertEqual(res.data['user']['linked_accounts'], accounts)
        self.assertEqual(self.me()['linked_accounts'], accounts)
        self.assertEqual(self.me()['email'], 'alice-emails@42.fr')

    def test_an_account_linked_before_has_no_email_until_its_next_sign_in(self):
        link(self.alice, 'google', 'google-emails-1')
        self.assertEqual(self.me()['linked_accounts'], [{'provider': 'google', 'email': None}])

        res = self.google('alice.music@gmail.com', client=APIClient())

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(self.me()['linked_accounts'], [{'provider': 'google', 'email': 'alice.music@gmail.com'}])

    def test_a_new_email_of_the_google_account_comes_at_the_next_link_or_sign_in(self):
        self.client.force_authenticate(self.alice)
        self.google('old@gmail.com')

        self.google('new@gmail.com')
        self.assertEqual(SocialAccount.objects.get(user=self.alice).email, 'new@gmail.com')

        self.google('newer@gmail.com', client=APIClient())
        self.assertEqual(SocialAccount.objects.get(user=self.alice).email, 'newer@gmail.com')

    def test_an_account_made_by_google_keeps_the_email(self):
        res = self.google('newcomer-emails@gmail.com', provider_user_id='google-emails-2', client=APIClient())

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['user']['linked_accounts'],
                         [{'provider': 'google', 'email': 'newcomer-emails@gmail.com'}])

    def test_the_accounts_come_the_oldest_first(self):
        first = link(self.alice, 'google', 'google-a')
        second = link(self.alice, 'facebook', 'facebook-b')
        SocialAccount.objects.filter(pk=first.pk).update(email='a@gmail.com')
        SocialAccount.objects.filter(pk=second.pk).update(email='b@facebook.com')

        self.assertEqual(self.me()['linked_accounts'], [
            {'provider': 'google', 'email': 'a@gmail.com'},
            {'provider': 'facebook', 'email': 'b@facebook.com'},
        ])
        self.assertEqual(self.me()['linked_providers'], ['facebook', 'google'])

    def test_an_account_of_somebody_else_is_still_refused(self):
        bob = make_user('bob-emails@42.fr')
        SocialAccount.objects.create(user=bob, provider='google', provider_user_id='google-emails-1',
                                     email='bob@gmail.com')
        self.client.force_authenticate(self.alice)

        res = self.google('bob@gmail.com')

        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(SocialAccount.objects.get(provider_user_id='google-emails-1').user, bob)
        self.assertEqual(self.me()['linked_accounts'], [])
