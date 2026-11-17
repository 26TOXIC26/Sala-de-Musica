"""
Free and Premium in the Playlist Editor (bonus VI.3, free vs paid; the rule is in `core/plans.py`).

A Free user makes playlists, adds, removes and moves songs, and shares a playlist with a friend as a
**viewer**. **Choosing who can edit** is Premium only: turning on *Only invited people can edit* (the
license, `requires_license`) and making a friend an **editor**. A call that a Free user may not make is a
403 `{"error": "...", "code": "premium_required"}`, checked in the backend (not only in the app).

Going back to Free takes nothing away: the license, the editors and the playlists that exist stay, and Free
only stops the owner from adding new ones.
"""
from django.contrib.auth import get_user_model
from django.test import TestCase
from rest_framework import status
from rest_framework.test import APIClient

from apps.playlists.models import Playlist, PlaylistMember
from apps.users.models import Friendship
from core import plans

User = get_user_model()


def make(name, plan='FREE'):
    return User.objects.create_user(
        email=f'{name}@42.fr', password='Password123!', display_name=name.title(),
        is_email_verified=True, plan=plan)


def befriend(a, b):
    Friendship.objects.create(sender=a, receiver=b, status='ACCEPTED')


def client_of(user):
    client = APIClient()
    client.force_authenticate(user=user)
    return client


def premium_refusal(test, res, message):
    test.assertEqual(res.status_code, status.HTTP_403_FORBIDDEN)
    test.assertEqual(res.data, {'error': message, 'code': 'premium_required'})


class FreeOwnerTests(TestCase):
    def setUp(self):
        self.owner = make('owner')
        self.friend = make('friend')
        befriend(self.owner, self.friend)
        self.client = client_of(self.owner)

    def members(self, playlist, user, role):
        return self.client.post(
            f'/api/playlists/{playlist.id}/members/', {'user_id': str(user.id), 'role': role}, format='json')

    def test_a_free_user_makes_playlists_and_adds_songs(self):
        made = self.client.post('/api/playlists/', {'title': 'Mine', 'is_public': True}, format='json')
        self.assertEqual(made.status_code, status.HTTP_201_CREATED)
        self.assertFalse(made.data['requires_license'])

        added = self.client.post(f"/api/playlists/{made.data['id']}/tracks/", {
            'track_id': '1', 'title': 'Song', 'artist': 'Band'}, format='json')
        self.assertEqual(added.status_code, status.HTTP_201_CREATED)

    def test_a_free_user_cannot_make_a_playlist_with_the_license(self):
        res = self.client.post(
            '/api/playlists/', {'title': 'Locked', 'requires_license': True}, format='json')

        premium_refusal(self, res, plans.LICENSE_NEEDS_PREMIUM)
        self.assertFalse(Playlist.objects.filter(title='Locked').exists())

    def test_a_free_user_cannot_turn_the_license_on(self):
        playlist = Playlist.objects.create(title='Open', creator=self.owner)

        res = self.client.patch(f'/api/playlists/{playlist.id}/', {'requires_license': True}, format='json')

        premium_refusal(self, res, plans.LICENSE_NEEDS_PREMIUM)
        playlist.refresh_from_db()
        self.assertFalse(playlist.requires_license)

    def test_the_refusal_does_not_hide_the_other_changes_of_a_good_call(self):
        playlist = Playlist.objects.create(title='Open', creator=self.owner)

        # Without the license in the body, the same call is fine.
        res = self.client.patch(f'/api/playlists/{playlist.id}/', {'title': 'Renamed'}, format='json')

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        playlist.refresh_from_db()
        self.assertEqual(playlist.title, 'Renamed')

    def test_a_free_owner_whose_playlist_has_the_license_already_can_still_change_it(self):
        # An owner who went back to Free: nothing is taken away.
        playlist = Playlist.objects.create(title='Locked', creator=self.owner, requires_license=True)

        renamed = self.client.patch(
            f'/api/playlists/{playlist.id}/', {'title': 'Locked, renamed', 'requires_license': True}, format='json')
        off = self.client.patch(f'/api/playlists/{playlist.id}/', {'requires_license': False}, format='json')

        self.assertEqual(renamed.status_code, status.HTTP_200_OK)
        self.assertEqual(off.status_code, status.HTTP_200_OK)
        playlist.refresh_from_db()
        self.assertEqual(playlist.title, 'Locked, renamed')
        self.assertFalse(playlist.requires_license)
        # And once it is off, turning it on again is Premium only.
        again = self.client.patch(f'/api/playlists/{playlist.id}/', {'requires_license': True}, format='json')
        premium_refusal(self, again, plans.LICENSE_NEEDS_PREMIUM)

    def test_a_free_user_cannot_make_a_friend_an_editor(self):
        playlist = Playlist.objects.create(title='Open', creator=self.owner)

        res = self.members(playlist, self.friend, 'EDITOR')

        premium_refusal(self, res, plans.EDITOR_NEEDS_PREMIUM)
        self.assertFalse(PlaylistMember.objects.filter(playlist=playlist, user=self.friend).exists())

    def test_a_free_user_can_share_a_playlist_with_a_friend_as_a_viewer(self):
        playlist = Playlist.objects.create(title='Private', creator=self.owner, is_public=False)

        res = self.members(playlist, self.friend, 'VIEWER')

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(PlaylistMember.objects.get(playlist=playlist, user=self.friend).role, 'VIEWER')

    def test_a_free_user_cannot_turn_a_viewer_into_an_editor(self):
        playlist = Playlist.objects.create(title='Private', creator=self.owner, is_public=False)
        PlaylistMember.objects.create(playlist=playlist, user=self.friend, role='VIEWER')

        by_role = self.client.patch(
            f'/api/playlists/{playlist.id}/members/{self.friend.id}/', {'role': 'EDITOR'}, format='json')
        by_invite = self.members(playlist, self.friend, 'EDITOR')

        premium_refusal(self, by_role, plans.EDITOR_NEEDS_PREMIUM)
        premium_refusal(self, by_invite, plans.EDITOR_NEEDS_PREMIUM)
        self.assertEqual(PlaylistMember.objects.get(playlist=playlist, user=self.friend).role, 'VIEWER')

    def test_an_editor_that_exists_stays_one_and_can_be_made_a_viewer(self):
        # The owner was Premium when they made this friend an editor, and went back to Free.
        playlist = Playlist.objects.create(title='Shared', creator=self.owner)
        PlaylistMember.objects.create(playlist=playlist, user=self.friend, role='EDITOR')

        same = self.members(playlist, self.friend, 'EDITOR')
        down = self.client.patch(
            f'/api/playlists/{playlist.id}/members/{self.friend.id}/', {'role': 'VIEWER'}, format='json')

        self.assertEqual(same.status_code, status.HTTP_200_OK)
        self.assertEqual(down.status_code, status.HTTP_200_OK)
        self.assertEqual(PlaylistMember.objects.get(playlist=playlist, user=self.friend).role, 'VIEWER')
        # Once a viewer, making them an editor again is Premium only.
        premium_refusal(self, self.members(playlist, self.friend, 'EDITOR'), plans.EDITOR_NEEDS_PREMIUM)

    def test_what_is_wrong_with_the_call_is_told_before_premium(self):
        stranger = make('stranger')
        playlist = Playlist.objects.create(title='Open', creator=self.owner)

        not_a_friend = self.members(playlist, stranger, 'EDITOR')
        the_owner = self.members(playlist, self.owner, 'EDITOR')

        self.assertEqual(not_a_friend.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(the_owner.status_code, status.HTTP_400_BAD_REQUEST)

    def test_a_refusal_has_the_error_and_the_code_and_nothing_else(self):
        playlist = Playlist.objects.create(title='Open', creator=self.owner)

        res = self.members(playlist, self.friend, 'EDITOR')

        self.assertEqual(set(res.data), {'error', 'code'})
        self.assertEqual(res.json()['code'], 'premium_required')


class PremiumOwnerTests(TestCase):
    def setUp(self):
        self.owner = make('owner', plan='PREMIUM')
        self.friend = make('friend')
        befriend(self.owner, self.friend)
        self.client = client_of(self.owner)

    def test_a_premium_user_makes_a_playlist_with_the_license(self):
        res = self.client.post('/api/playlists/', {'title': 'Locked', 'requires_license': True}, format='json')

        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        self.assertTrue(res.data['requires_license'])

    def test_a_premium_user_turns_the_license_on_and_off(self):
        playlist = Playlist.objects.create(title='Open', creator=self.owner)

        on = self.client.patch(f'/api/playlists/{playlist.id}/', {'requires_license': True}, format='json')
        off = self.client.patch(f'/api/playlists/{playlist.id}/', {'requires_license': False}, format='json')

        self.assertEqual((on.status_code, on.data['requires_license']), (status.HTTP_200_OK, True))
        self.assertEqual((off.status_code, off.data['requires_license']), (status.HTTP_200_OK, False))

    def test_a_premium_user_makes_a_friend_an_editor_and_changes_the_role(self):
        playlist = Playlist.objects.create(title='Shared', creator=self.owner)

        invite = self.client.post(
            f'/api/playlists/{playlist.id}/members/', {'user_id': str(self.friend.id), 'role': 'EDITOR'}, format='json')
        down = self.client.patch(
            f'/api/playlists/{playlist.id}/members/{self.friend.id}/', {'role': 'VIEWER'}, format='json')
        up = self.client.patch(
            f'/api/playlists/{playlist.id}/members/{self.friend.id}/', {'role': 'EDITOR'}, format='json')

        self.assertEqual(invite.status_code, status.HTTP_200_OK)
        self.assertEqual(down.status_code, status.HTTP_200_OK)
        self.assertEqual(up.status_code, status.HTTP_200_OK)
        self.assertEqual(PlaylistMember.objects.get(playlist=playlist, user=self.friend).role, 'EDITOR')

    def test_the_refusal_goes_away_when_the_user_switches_to_premium(self):
        # The path of the app: the call is refused, the user presses *Switch to Premium*, the call is made again.
        free = make('free')
        befriend(free, self.friend)
        client = client_of(free)
        playlist = Playlist.objects.create(title='Mine', creator=free)
        invite = {'user_id': str(self.friend.id), 'role': 'EDITOR'}
        url = f'/api/playlists/{playlist.id}/members/'

        refused = client.post(url, invite, format='json')
        switched = client.post('/api/users/me/plan/', {'plan': 'PREMIUM'}, format='json')
        again = client.post(url, invite, format='json')

        self.assertEqual(refused.status_code, status.HTTP_403_FORBIDDEN)
        self.assertEqual(refused.data['code'], 'premium_required')
        self.assertEqual(switched.status_code, status.HTTP_200_OK)
        self.assertEqual(again.status_code, status.HTTP_200_OK)


class WhoseOfferCountsTests(TestCase):
    """The offer of the **owner** decides who can edit; the offer of an editor does not matter."""

    def setUp(self):
        self.owner = make('owner', plan='PREMIUM')
        self.free_editor = make('freeeditor')
        self.viewer = make('viewer')
        self.playlist = Playlist.objects.create(title='Locked', creator=self.owner, requires_license=True)
        PlaylistMember.objects.create(playlist=self.playlist, user=self.owner, role='OWNER')
        PlaylistMember.objects.create(playlist=self.playlist, user=self.free_editor, role='EDITOR')
        PlaylistMember.objects.create(playlist=self.playlist, user=self.viewer, role='VIEWER')
        self.song = {'track_id': '1', 'title': 'Song', 'artist': 'Band'}

    def add(self, user):
        return client_of(user).post(f'/api/playlists/{self.playlist.id}/tracks/', self.song, format='json')

    def test_a_free_editor_of_a_premium_playlist_edits_it(self):
        self.assertEqual(self.add(self.free_editor).status_code, status.HTTP_201_CREATED)

    def test_the_owner_going_back_to_free_does_not_stop_the_editors(self):
        client_of(self.owner).post('/api/users/me/plan/', {'plan': 'FREE'}, format='json')

        # The license and the editors stay as they were: the editor edits, the viewer still cannot.
        self.assertEqual(self.add(self.free_editor).status_code, status.HTTP_201_CREATED)
        self.assertEqual(self.add(self.viewer).status_code, status.HTTP_403_FORBIDDEN)
        self.playlist.refresh_from_db()
        self.assertTrue(self.playlist.requires_license)

    def test_a_free_editor_cannot_invite_anybody_the_creator_does(self):
        friend = make('friend')
        befriend(self.free_editor, friend)

        res = client_of(self.free_editor).post(
            f'/api/playlists/{self.playlist.id}/members/', {'user_id': str(friend.id), 'role': 'VIEWER'}, format='json')

        self.assertEqual(res.status_code, status.HTTP_403_FORBIDDEN)
        self.assertEqual(res.data, {'error': 'Only the playlist creator can invite members.'})
