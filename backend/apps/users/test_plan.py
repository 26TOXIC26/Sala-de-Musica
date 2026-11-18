"""
The two offers, Free and Premium (bonus VI.3, free vs paid): a new account is Free, the user switches
with `POST users/me/plan/` (there is no payment), and the profile says which offer the user is on.
What Premium adds (choosing who can edit a playlist) is tested in `apps/playlists/test_premium.py`.
"""
from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.test import TestCase, override_settings
from rest_framework import status
from rest_framework.test import APIClient

from apps.authentication.test_api_docs import MEMORY_CACHE, schema
from apps.devices.models import Device, DeviceDelegation
from apps.events.models import EventInvite, EventRoom
from apps.playlists.models import Playlist, PlaylistMember
from apps.users.models import Friendship
from core import plans

User = get_user_model()

URL = '/api/users/me/plan/'


def make(email, **extra):
    return User.objects.create_user(
        email=email, password='Password123!', display_name=email.split('@')[0].title(),
        is_email_verified=True, **extra)


def client_of(user=None):
    client = APIClient()
    if user is not None:
        client.force_authenticate(user=user)
    return client


class ThePlansTests(TestCase):
    def test_the_constants_of_the_backend_are_the_choices_of_the_model(self):
        choices = [value for value, _ in User._meta.get_field('plan').choices]
        self.assertEqual(choices, list(plans.PLANS))
        self.assertEqual(User._meta.get_field('plan').default, plans.FREE)

    def test_a_user_is_premium_only_on_the_premium_plan(self):
        self.assertFalse(plans.is_premium(make('free@42.fr')))
        self.assertTrue(plans.is_premium(make('paid@42.fr', plan=plans.PREMIUM)))
        # Something that is not a user (an anonymous visitor) is not Premium.
        self.assertFalse(plans.is_premium(object()))


class SwitchTests(TestCase):
    def setUp(self):
        self.user = make('maya@42.fr')

    def test_a_new_account_is_free_and_the_profile_says_so(self):
        res = client_of(self.user).get('/api/users/me/')

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['plan'], 'FREE')

    @override_settings(CACHES=MEMORY_CACHE)
    def test_an_account_that_registers_through_the_api_is_free(self):
        cache.clear()
        res = client_of().post('/api/auth/register/', {
            'email': 'new@42.fr', 'password': 'SecurePassword123!', 'display_name': 'New'}, format='json')

        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        self.assertEqual(User.objects.get(email='new@42.fr').plan, 'FREE')

    def test_the_user_switches_to_premium_and_back_to_free(self):
        client = client_of(self.user)

        up = client.post(URL, {'plan': 'PREMIUM'}, format='json')
        self.user.refresh_from_db()
        self.assertEqual(up.status_code, status.HTTP_200_OK)
        self.assertEqual(self.user.plan, 'PREMIUM')
        self.assertEqual(client.get('/api/users/me/').data['plan'], 'PREMIUM')

        down = client.post(URL, {'plan': 'FREE'}, format='json')
        self.user.refresh_from_db()
        self.assertEqual(down.status_code, status.HTTP_200_OK)
        self.assertEqual(self.user.plan, 'FREE')

    def test_the_answer_is_the_whole_profile_with_the_new_plan(self):
        res = client_of(self.user).post(URL, {'plan': 'PREMIUM'}, format='json')

        self.assertEqual(res.data['plan'], 'PREMIUM')
        self.assertEqual(res.data['email'], 'maya@42.fr')
        self.assertEqual(res.data['display_name'], 'Maya')
        # The private notes are in it too, like in `GET users/me/`: it is the profile of the user.
        self.assertIn('private_notes', res.data)

    def test_switching_to_the_plan_that_the_user_is_on_changes_nothing(self):
        client = client_of(self.user)
        self.assertEqual(client.post(URL, {'plan': 'FREE'}, format='json').status_code, status.HTTP_200_OK)
        self.user.refresh_from_db()
        self.assertEqual(self.user.plan, 'FREE')

    def test_a_plan_that_does_not_exist_is_a_400_and_nothing_changes(self):
        client = client_of(self.user)
        for body in ({'plan': 'GOLD'}, {'plan': 'premium'}, {'plan': ''}, {}):
            res = client.post(URL, body, format='json')
            self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST, body)
            self.assertIn('plan', res.data, body)
        self.user.refresh_from_db()
        self.assertEqual(self.user.plan, 'FREE')

    def test_a_login_is_needed(self):
        res = client_of().post(URL, {'plan': 'PREMIUM'}, format='json')
        self.assertEqual(res.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_only_the_plan_of_the_caller_changes(self):
        other = make('other@42.fr')

        client_of(self.user).post(URL, {'plan': 'PREMIUM'}, format='json')

        other.refresh_from_db()
        self.assertEqual(other.plan, 'FREE')

    def test_the_profile_cannot_write_the_plan(self):
        # The plan changes only through `POST users/me/plan/`: `PATCH users/me/` ignores it (a 200, like for the email).
        res = client_of(self.user).patch(
            '/api/users/me/', {'plan': 'PREMIUM', 'display_name': 'Maya Two'}, format='json')

        self.user.refresh_from_db()
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(self.user.display_name, 'Maya Two')
        self.assertEqual(self.user.plan, 'FREE')

    def test_nobody_else_sees_the_name_of_the_offer_of_a_user(self):
        # Others only get the public mark `is_premium` (see `PremiumMarkTests`), never `plan` itself.
        paid = make('paid@42.fr', plan='PREMIUM')
        friend = make('friend@42.fr')
        Friendship.objects.create(sender=friend, receiver=paid, status='ACCEPTED')

        as_stranger = client_of(self.user).get(f'/api/users/{paid.id}/')
        as_friend = client_of(friend).get(f'/api/users/{paid.id}/')

        self.assertEqual(as_stranger.status_code, status.HTTP_200_OK)
        self.assertNotIn('plan', as_stranger.data)
        self.assertNotIn('plan', as_friend.data)
        # The user sees it on their own profile page.
        self.assertEqual(client_of(paid).get(f'/api/users/{paid.id}/').data['plan'], 'PREMIUM')


class PremiumMarkTests(TestCase):
    """
    A Premium account is marked in its profile (the badge *Premium account* and the ring around the
    picture, in the app): everybody who opens the profile gets `is_premium`, a yes or no and nothing more.
    """

    def setUp(self):
        self.viewer = make('viewer@42.fr')
        self.paid = make('paid@42.fr', plan=plans.PREMIUM)
        self.free = make('free@42.fr')

    def test_a_stranger_sees_that_a_premium_account_is_premium(self):
        res = client_of(self.viewer).get(f'/api/users/{self.paid.id}/')

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertIs(res.data['is_premium'], True)

    def test_a_free_account_is_not_marked(self):
        res = client_of(self.viewer).get(f'/api/users/{self.free.id}/')

        self.assertIs(res.data['is_premium'], False)

    def test_a_friend_gets_the_mark_with_the_friends_only_text(self):
        Friendship.objects.create(sender=self.viewer, receiver=self.paid, status='ACCEPTED')

        res = client_of(self.viewer).get(f'/api/users/{self.paid.id}/')

        self.assertIs(res.data['is_premium'], True)
        self.assertIn('friends_only_bio', res.data)

    def test_the_search_carries_the_mark_too(self):
        res = client_of(self.viewer).get('/api/users/search/', {'q': 'paid'})

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual([row['is_premium'] for row in res.data], [True])

    def test_it_follows_the_offer_of_the_account_both_ways(self):
        owner = client_of(self.free)
        owner.post(URL, {'plan': 'PREMIUM'}, format='json')
        self.assertIs(client_of(self.viewer).get(f'/api/users/{self.free.id}/').data['is_premium'], True)

        owner.post(URL, {'plan': 'FREE'}, format='json')
        self.assertIs(client_of(self.viewer).get(f'/api/users/{self.free.id}/').data['is_premium'], False)

    def test_it_is_only_a_yes_or_no_and_the_private_parts_stay_private(self):
        res = client_of(self.viewer).get(f'/api/users/{self.paid.id}/')

        self.assertNotIn('plan', res.data)
        self.assertNotIn('private_notes', res.data)
        self.assertNotIn('email', res.data)

    def test_it_costs_no_query_more(self):
        # The mark is read from the user that the call loaded already: the 3 queries are the user, the
        # check of the friendship, and the line of the audit log.
        with self.assertNumQueries(3):
            client_of(self.viewer).get(f'/api/users/{self.paid.id}/')


class PremiumMarkEverywhereTests(TestCase):
    """
    The mark is sent wherever a person comes with their name and picture, so the app can draw the ring
    around the picture in every list: the friends, the members and the creator of a playlist, the host of a
    room, and the people of the devices. Only a yes or no, and always there (`false` for a Free account).
    """

    def setUp(self):
        self.paid = make('paid@42.fr', plan=plans.PREMIUM)
        self.free = make('free@42.fr')
        self.paid_client = client_of(self.paid)
        self.free_client = client_of(self.free)

    def test_the_friendships_have_the_mark_of_both_sides(self):
        Friendship.objects.create(sender=self.paid, receiver=self.free, status='ACCEPTED')

        for client in (self.paid_client, self.free_client):
            row = client.get('/api/users/friendships/').data[0]
            self.assertIs(row['sender_is_premium'], True)
            self.assertIs(row['receiver_is_premium'], False)

    def test_a_friend_request_that_was_just_made_has_the_marks(self):
        res = self.paid_client.post('/api/users/friendships/', {'receiver': str(self.free.id)}, format='json')

        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        self.assertIs(res.data['sender_is_premium'], True)
        self.assertIs(res.data['receiver_is_premium'], False)

    def test_the_members_of_a_playlist_have_the_mark(self):
        playlist = Playlist.objects.create(title='Mix', creator=self.paid)
        PlaylistMember.objects.create(playlist=playlist, user=self.free, role='EDITOR')

        rows = {r['user_name']: r for r in self.free_client.get(f'/api/playlists/{playlist.id}/members/').data}

        self.assertIs(rows['Paid']['user_is_premium'], True)
        self.assertIs(rows['Free']['user_is_premium'], False)

    def test_the_creator_of_a_playlist_has_the_mark(self):
        playlist = Playlist.objects.create(title='Mix', creator=self.paid)
        Playlist.objects.create(title='Mine', creator=self.free)

        rows = {r['title']: r for r in self.free_client.get('/api/playlists/').data}
        detail = self.free_client.get(f'/api/playlists/{playlist.id}/').data

        self.assertIs(rows['Mix']['creator_is_premium'], True)
        self.assertIs(rows['Mine']['creator_is_premium'], False)
        self.assertIs(detail['creator_is_premium'], True)

    def test_the_host_of_a_room_and_of_an_invitation_has_the_mark(self):
        EventRoom.objects.create(title='Rooftop', creator=self.paid)
        private = EventRoom.objects.create(title='Secret', creator=self.paid, is_public=False)
        EventInvite.objects.create(event=private, user=self.free)

        listed = self.free_client.get('/api/events/').data
        invited = self.free_client.get('/api/events/invitations/').data

        self.assertTrue(listed)
        self.assertTrue(all(row['creator_is_premium'] is True for row in listed))
        self.assertIs(invited[0]['creator_is_premium'], True)

    def test_the_people_of_the_devices_have_the_mark(self):
        Friendship.objects.create(sender=self.paid, receiver=self.free, status='ACCEPTED')
        device = Device.objects.create(owner=self.paid, client_id='paid-phone', name='Pixel')
        DeviceDelegation.objects.create(device=device, user=self.free, scope=DeviceDelegation.FULL)

        shared = self.free_client.get('/api/devices/shared-with-me/').data[0]
        mine = self.paid_client.get('/api/devices/').data[0]

        self.assertIs(shared['owner']['is_premium'], True)
        self.assertIs(mine['delegations'][0]['user']['is_premium'], False)

    def test_it_follows_the_offer_everywhere(self):
        playlist = Playlist.objects.create(title='Mix', creator=self.free)
        self.assertIs(self.paid_client.get(f'/api/playlists/{playlist.id}/').data['creator_is_premium'], False)

        client_of(self.free).post(URL, {'plan': 'PREMIUM'}, format='json')

        self.assertIs(self.paid_client.get(f'/api/playlists/{playlist.id}/').data['creator_is_premium'], True)

    def test_it_is_a_boolean_in_every_serializer_of_the_docs(self):
        docs = schema()['components']['schemas']

        for name, field in (
            ('Friendship', 'sender_is_premium'),
            ('Friendship', 'receiver_is_premium'),
            ('PlaylistMember', 'user_is_premium'),
            ('Playlist', 'creator_is_premium'),
            ('EventRoom', 'creator_is_premium'),
            ('Person', 'is_premium'),
        ):
            mark = docs[name]['properties'][field]
            self.assertEqual(mark['type'], 'boolean', f'{name}.{field}')
            self.assertTrue(mark['readOnly'], f'{name}.{field}')


class ApiDocsTests(TestCase):
    def test_the_public_mark_is_a_boolean_in_the_docs(self):
        docs = schema()['components']['schemas']

        for name in ('PublicProfile', 'FriendProfile'):
            mark = docs[name]['properties']['is_premium']
            self.assertEqual(mark['type'], 'boolean', name)
            self.assertTrue(mark['readOnly'], name)
            self.assertNotIn('plan', docs[name]['properties'], name)

    def test_the_switch_is_in_the_docs_with_its_two_plans(self):
        docs = schema()

        operation = docs['paths']['/api/users/me/plan/']['post']
        body = operation['requestBody']['content']['application/json']['schema']['$ref'].split('/')[-1]
        plan = docs['components']['schemas'][body]['properties']['plan']
        # The choices are a named enum of the docs (a `$ref`, maybe inside `allOf`), or written in the field itself.
        if 'allOf' in plan:
            plan = plan['allOf'][0]
        if '$ref' in plan:
            plan = docs['components']['schemas'][plan['$ref'].split('/')[-1]]
        self.assertEqual(plan['enum'], ['FREE', 'PREMIUM'])
        self.assertIn('200', operation['responses'])

    def test_the_playlist_calls_that_need_premium_say_so_in_the_docs(self):
        docs = schema()

        for address, method in (
            ('/api/playlists/', 'post'),
            ('/api/playlists/{playlist_id}/', 'patch'),
            ('/api/playlists/{playlist_id}/members/', 'post'),
            ('/api/playlists/{playlist_id}/members/{user_id}/', 'patch'),
        ):
            answers = docs['paths'][address][method]['responses']
            self.assertIn('403', answers, f'{method.upper()} {address}')
            ref = answers['403']['content']['application/json']['schema']['$ref'].split('/')[-1]
            self.assertEqual(ref, 'PremiumRequiredAnswer', f'{method.upper()} {address}')
