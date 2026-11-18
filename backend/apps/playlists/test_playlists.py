from django.core.management import call_command
from django.db import connection
from django.test.utils import CaptureQueriesContext
from django.test import TestCase
from django.contrib.auth import get_user_model
from rest_framework.test import APIClient
from rest_framework import status
from apps.playlists.models import Playlist, PlaylistMember, PlaylistTrack
from apps.users.models import Friendship
from apps.playlists.services import calculate_fractional_position, reorder_playlist_track_atomic, ConcurrentConflictError

User = get_user_model()


def befriend(user_a, user_b):
    """Makes the two users friends: only a friend can be put in a playlist (gap G25)."""
    Friendship.objects.create(sender=user_a, receiver=user_b, status='ACCEPTED')

class PlaylistEditorTests(TestCase):
    def setUp(self):
        # Premium: the license and the editors are Premium only (core/plans.py); test_premium.py has the Free side.
        self.user = User.objects.create_user(email='dj@42.fr', password='Password123!', display_name='DJ 42', is_email_verified=True, plan='PREMIUM')
        self.client = APIClient()
        self.client.force_authenticate(user=self.user)

        self.playlist = Playlist.objects.create(
            title='House Classics',
            creator=self.user,
            is_public=True,
            version=1
        )

        self.t1 = PlaylistTrack.objects.create(playlist=self.playlist, track_id='1', title='Track 1', artist='Art 1', position=1000.0, added_by=self.user)
        self.t2 = PlaylistTrack.objects.create(playlist=self.playlist, track_id='2', title='Track 2', artist='Art 2', position=2000.0, added_by=self.user)
        self.t3 = PlaylistTrack.objects.create(playlist=self.playlist, track_id='3', title='Track 3', artist='Art 3', position=3000.0, added_by=self.user)

    def test_fractional_position_calculation(self):
        # Moving between 1000.0 and 2000.0 -> 1500.0
        pos = calculate_fractional_position(1000.0, 2000.0)
        self.assertEqual(pos, 1500.0)

        # Moving to beginning before 1000.0 -> 500.0
        pos_start = calculate_fractional_position(None, 1000.0)
        self.assertEqual(pos_start, 500.0)

        # Moving to end after 3000.0 -> 4000.0
        pos_end = calculate_fractional_position(3000.0, None)
        self.assertEqual(pos_end, 4000.0)

    def test_occ_concurrency_conflict(self):
        reorder_url = f'/api/playlists/{self.playlist.id}/reorder/'

        # Client sends request with expected_version = 1 (current)
        res = self.client.put(reorder_url, {
            'track_id': str(self.t3.id),
            'prev_position': 1000.0,
            'next_position': 2000.0,
            'expected_version': 1
        })
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['new_version'], 2)

        # Another client attempts reorder with stale expected_version = 1
        conflict_res = self.client.put(reorder_url, {
            'track_id': str(self.t2.id),
            'prev_position': 2000.0,
            'next_position': 3000.0,
            'expected_version': 1  # STALE VERSION!
        })
        self.assertEqual(conflict_res.status_code, status.HTTP_409_CONFLICT)
        self.assertTrue(conflict_res.data['conflict'])

    def test_playlist_permissions_and_members(self):
        other_user = User.objects.create_user(email='guest@42.fr', password='Password123!', display_name='Guest', is_email_verified=True)
        other_client = APIClient()
        other_client.force_authenticate(user=other_user)

        # 1. Creator creates a private playlist
        priv = Playlist.objects.create(title='Private VIP Set', creator=self.user, is_public=False)

        # 2. Guest lists playlists -> private playlist is hidden
        res = other_client.get('/api/playlists/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        ids = [p['id'] for p in res.data]
        self.assertNotIn(str(priv.id), ids)

        # 3. Creator invites Guest as EDITOR (only a friend can be added: gap G25)
        befriend(self.user, other_user)
        invite_res = self.client.post(f'/api/playlists/{priv.id}/members/', {
            'user_id': str(other_user.id),
            'role': 'EDITOR'
        })
        self.assertEqual(invite_res.status_code, status.HTTP_200_OK)

        # 4. Guest lists playlists -> private playlist is now visible
        res_after = other_client.get('/api/playlists/')
        ids_after = [p['id'] for p in res_after.data]
        self.assertIn(str(priv.id), ids_after)

    def test_playlist_license_invited_only_editing(self):
        other_user = User.objects.create_user(email='spectator@42.fr', password='Password123!', display_name='Spectator', is_email_verified=True)
        spectator_client = APIClient()
        spectator_client.force_authenticate(user=other_user)

        # Playlist is public to listen to, but has license requiring invited editors
        licensed_playlist = Playlist.objects.create(
            title='Licensed Radio',
            creator=self.user,
            is_public=True,
            requires_license=True
        )

        # 1. Non-editor spectator tries to add a track -> 403 Forbidden
        add_fail = spectator_client.post(f'/api/playlists/{licensed_playlist.id}/tracks/', {
            'track_id': 'song-spec',
            'title': 'Hacker Track',
            'artist': 'Unauthorized'
        })
        self.assertEqual(add_fail.status_code, status.HTTP_403_FORBIDDEN)
        self.assertIn('editor permissions', add_fail.data['error'])

        # 2. Creator invites spectator with EDITOR role (only a friend can be added: gap G25)
        befriend(self.user, other_user)
        self.client.post(f'/api/playlists/{licensed_playlist.id}/members/', {
            'user_id': str(other_user.id),
            'role': 'EDITOR'
        })

        # 3. Now the invited editor can add tracks
        add_ok = spectator_client.post(f'/api/playlists/{licensed_playlist.id}/tracks/', {
            'track_id': 'song-spec-ok',
            'title': 'Allowed Track',
            'artist': 'Official Editor'
        })
        self.assertEqual(add_ok.status_code, status.HTTP_201_CREATED)

    def test_add_and_remove_track(self):
        # 1. Add track
        add_res = self.client.post(f'/api/playlists/{self.playlist.id}/tracks/', {
            'track_id': 'new-4',
            'title': 'Track 4',
            'artist': 'Art 4',
            'duration_sec': 210
        })
        self.assertEqual(add_res.status_code, status.HTTP_201_CREATED)
        new_track_id = add_res.data['id']
        self.assertEqual(add_res.data['position'], 4000.0)

        # 2. Remove track
        del_res = self.client.delete(f'/api/playlists/{self.playlist.id}/tracks/{new_track_id}/')
        self.assertEqual(del_res.status_code, status.HTTP_200_OK)
        self.assertEqual(del_res.data['message'], 'Track removed from playlist.')


class PlaylistTracksListTests(TestCase):
    """Gap G8 (mini phase 5.1): `GET playlists/{id}/tracks/` gave 405. The list was an
    `@action` of the viewset at the same address as the route that adds a track, and that
    route is listed first, so the `GET` always reached a view that only had `post`."""

    def setUp(self):
        self.host = User.objects.create_user(email='host@42.fr', password='Password123!', display_name='Host', is_email_verified=True)
        self.member = User.objects.create_user(email='member@42.fr', password='Password123!', display_name='Member', is_email_verified=True)
        self.stranger = User.objects.create_user(email='stranger@42.fr', password='Password123!', display_name='Stranger', is_email_verified=True)
        self.public = Playlist.objects.create(title='Open Radio', creator=self.host, is_public=True)
        self.private = Playlist.objects.create(title='Private Set', creator=self.host, is_public=False)
        PlaylistMember.objects.create(playlist=self.private, user=self.member, role='VIEWER')
        # Made in another order than their places: the list follows `position`.
        for position, title in ((3000.0, 'Third'), (1000.0, 'First'), (2000.0, 'Second')):
            PlaylistTrack.objects.create(playlist=self.public, track_id=f't-{title}', title=title, artist='Artist', position=position, added_by=self.host)
        PlaylistTrack.objects.create(playlist=self.private, track_id='secret', title='Secret Song', artist='Nobody', position=1000.0, added_by=self.host)

    def client_of(self, user=None):
        client = APIClient()
        if user is not None:
            client.force_authenticate(user=user)
        return client

    def list_tracks(self, user, playlist):
        return self.client_of(user).get(f'/api/playlists/{playlist.id}/tracks/')

    def test_the_list_gives_the_songs_in_the_order_of_their_position(self):
        res = self.list_tracks(self.host, self.public)

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual([t['title'] for t in res.data], ['First', 'Second', 'Third'])
        self.assertEqual([t['position'] for t in res.data], [1000.0, 2000.0, 3000.0])

    def test_a_row_has_the_fields_of_a_playlist_track(self):
        res = self.list_tracks(self.host, self.public)

        self.assertEqual(
            set(res.data[0].keys()),
            {'id', 'track_id', 'title', 'artist', 'album_art_url', 'preview_audio_url',
             'duration_sec', 'position', 'added_by', 'added_by_name', 'added_at'},
        )

    def test_it_is_the_same_list_as_the_tracks_of_the_playlist_detail(self):
        listed = self.list_tracks(self.host, self.public).data
        detail = self.client_of(self.host).get(f'/api/playlists/{self.public.id}/').data['tracks']

        self.assertEqual(listed, detail)

    def test_a_playlist_with_no_song_gives_an_empty_list(self):
        empty = Playlist.objects.create(title='Empty', creator=self.host, is_public=True)

        res = self.list_tracks(self.host, empty)

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data, [])

    def test_only_the_songs_of_that_playlist_are_in_the_list(self):
        res = self.list_tracks(self.host, self.private)

        self.assertEqual([t['title'] for t in res.data], ['Secret Song'])

    def test_anybody_can_list_a_public_playlist(self):
        res = self.list_tracks(self.stranger, self.public)

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(len(res.data), 3)

    def test_the_creator_and_a_member_can_list_a_private_playlist(self):
        for user in (self.host, self.member):
            res = self.list_tracks(user, self.private)
            self.assertEqual(res.status_code, status.HTTP_200_OK, user.email)
            self.assertEqual(len(res.data), 1, user.email)

    def test_a_stranger_gets_a_404_for_a_private_playlist_like_for_its_detail(self):
        res = self.list_tracks(self.stranger, self.private)
        detail = self.client_of(self.stranger).get(f'/api/playlists/{self.private.id}/')

        self.assertEqual(res.status_code, status.HTTP_404_NOT_FOUND)
        self.assertEqual(res.status_code, detail.status_code)
        # Nothing of the playlist is in the answer.
        self.assertNotIn('Secret', str(res.data))

    def test_a_playlist_that_does_not_exist_is_a_404(self):
        res = self.client_of(self.host).get('/api/playlists/6a2f41a3-c0f3-4e8f-9d3a-1f4f2f8f2a11/tracks/')

        self.assertEqual(res.status_code, status.HTTP_404_NOT_FOUND)

    def test_no_login_is_a_401(self):
        res = self.client_of().get(f'/api/playlists/{self.public.id}/tracks/')

        self.assertEqual(res.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_the_list_follows_an_added_song_a_removed_song_and_a_reorder(self):
        host = self.client_of(self.host)
        added = host.post(f'/api/playlists/{self.public.id}/tracks/', {'track_id': 'new', 'title': 'Fourth', 'artist': 'A'})
        self.assertEqual(added.status_code, status.HTTP_201_CREATED)
        self.assertEqual([t['title'] for t in self.list_tracks(self.host, self.public).data], ['First', 'Second', 'Third', 'Fourth'])

        host.delete(f'/api/playlists/{self.public.id}/tracks/{added.data["id"]}/')
        self.assertEqual([t['title'] for t in self.list_tracks(self.host, self.public).data], ['First', 'Second', 'Third'])

        third = PlaylistTrack.objects.get(playlist=self.public, title='Third')
        moved = host.put(f'/api/playlists/{self.public.id}/reorder/', {
            'track_id': str(third.id), 'prev_position': None, 'next_position': 1000.0, 'expected_version': 1,
        }, format='json')
        self.assertEqual(moved.status_code, status.HTTP_200_OK)
        self.assertEqual([t['title'] for t in self.list_tracks(self.host, self.public).data], ['Third', 'First', 'Second'])

    def test_adding_a_song_is_still_a_post_at_the_same_address(self):
        res = self.client_of(self.host).post(f'/api/playlists/{self.public.id}/tracks/', {'track_id': 'x', 'title': 'X', 'artist': 'Y'})

        self.assertEqual(res.status_code, status.HTTP_201_CREATED)

    def test_other_methods_are_still_refused(self):
        for method in ('put', 'patch', 'delete'):
            res = getattr(self.client_of(self.host), method)(f'/api/playlists/{self.public.id}/tracks/')
            self.assertEqual(res.status_code, status.HTTP_405_METHOD_NOT_ALLOWED, method)


class PlaylistTrackLongTextTests(TestCase):
    """Gap G24 (found in 4.17 for events, fixed here for playlists in 5.1): a real Deezer
    preview address has about 270 characters and the column held 200, so adding any real
    song to a playlist was a 500 error (`value too long for type character varying(200)`).
    The columns hold 1000 now, and a text that is longer than a column is a 400."""

    PREVIEW = (
        'https://cdnt-preview.dzcdn.net/api/1/1/d/6/b/0/d6bc80aadfa1d7625d59a6620f229371.mp3'
        '?hdnea=exp=1792970953~acl=/api/1/1/d/6/b/0/d6bc80aadfa1d7625d59a6620f229371.mp3*'
        '~data=user_id=0,application_id=42~hmac=91c3f1612308569f42b8207c3af4d3515167619c7ea7608920d2bc4f234cab9d'
    )
    COVER = 'https://cdn-images.dzcdn.net/images/cover/311bba0fc112d15f72c8b5a65f04ba3b/500x500-000000-80-0-0.jpg'

    def setUp(self):
        self.host = User.objects.create_user(email='host@42.fr', password='Password123!', display_name='Host', is_email_verified=True)
        self.playlist = Playlist.objects.create(title='Real songs', creator=self.host, is_public=True)
        self.client = APIClient()
        self.client.force_authenticate(user=self.host)

    def add(self, **changes):
        body = {'track_id': '67238732', 'title': 'Instant Crush', 'artist': 'Daft Punk',
                'album_art_url': self.COVER, 'preview_audio_url': self.PREVIEW, 'duration_sec': 337}
        body.update(changes)
        return self.client.post(f'/api/playlists/{self.playlist.id}/tracks/', body)

    def test_the_preview_address_of_a_real_song_is_longer_than_200_and_is_kept(self):
        self.assertGreater(len(self.PREVIEW), 200)

        res = self.add()

        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        self.assertEqual(res.data['preview_audio_url'], self.PREVIEW)
        listed = self.client.get(f'/api/playlists/{self.playlist.id}/tracks/')
        self.assertEqual(listed.data[0]['preview_audio_url'], self.PREVIEW)
        self.assertEqual(listed.data[0]['album_art_url'], self.COVER)

    def test_an_address_of_1000_characters_is_kept_and_1001_is_a_400(self):
        long_address = 'https://example.com/' + 'a' * 980
        self.assertEqual(len(long_address), 1000)
        self.assertEqual(self.add(preview_audio_url=long_address).status_code, status.HTTP_201_CREATED)

        res = self.add(track_id='another', preview_audio_url=long_address + 'b')

        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('preview_audio_url', res.data)
        self.assertEqual(PlaylistTrack.objects.filter(playlist=self.playlist).count(), 1)

    def test_a_cover_of_1001_characters_is_a_400(self):
        res = self.add(album_art_url='https://example.com/' + 'a' * 981)

        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('album_art_url', res.data)

    def test_a_title_or_an_artist_longer_than_the_column_is_a_400_not_a_500(self):
        for field in ('title', 'artist'):
            self.assertEqual(self.add(**{field: 'x' * 255}).status_code, status.HTTP_201_CREATED, field)
            PlaylistTrack.objects.filter(playlist=self.playlist).delete()
            res = self.add(**{field: 'x' * 256})
            self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST, field)
            self.assertIn(field, res.data)

    def test_a_track_id_longer_than_100_is_a_400(self):
        self.assertEqual(self.add(track_id='1' * 100).status_code, status.HTTP_201_CREATED)
        res = self.add(track_id='1' * 101)
        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('track_id', res.data)

    def test_a_song_with_no_cover_and_no_preview_is_still_fine(self):
        res = self.client.post(f'/api/playlists/{self.playlist.id}/tracks/', {'track_id': '7', 'title': 'Plain', 'artist': 'Nobody'})

        self.assertEqual(res.status_code, status.HTTP_201_CREATED)


class PlaylistMembersTests(TestCase):
    """Gap G9 (mini phase 5.2): the members of a playlist could only be added. Now they can be
    listed (`GET .../members/`), their role changed (`PATCH .../members/{user_id}/`) and they
    can be removed (`DELETE .../members/{user_id}/`); the playlist says `my_role` and
    `members_count`."""

    def setUp(self):
        # Premium: the license and the editors are Premium only (core/plans.py); test_premium.py has the Free side.
        self.owner = User.objects.create_user(email='owner@42.fr', password='Password123!', display_name='Owner', is_email_verified=True, plan='PREMIUM')
        self.editor = User.objects.create_user(email='editor@42.fr', password='Password123!', display_name='Editor', is_email_verified=True)
        self.viewer = User.objects.create_user(email='viewer@42.fr', password='Password123!', display_name='Viewer', is_email_verified=True)
        self.stranger = User.objects.create_user(email='stranger@42.fr', password='Password123!', display_name='Stranger', is_email_verified=True)
        self.playlist = Playlist.objects.create(title='Shared Set', creator=self.owner, is_public=True)
        # The viewer joined before the editor: the list is by role, then by time.
        PlaylistMember.objects.create(playlist=self.playlist, user=self.owner, role='OWNER')
        PlaylistMember.objects.create(playlist=self.playlist, user=self.viewer, role='VIEWER')
        PlaylistMember.objects.create(playlist=self.playlist, user=self.editor, role='EDITOR')
        self.private = Playlist.objects.create(title='Private Set', creator=self.owner, is_public=False)
        PlaylistMember.objects.create(playlist=self.private, user=self.owner, role='OWNER')
        PlaylistMember.objects.create(playlist=self.private, user=self.editor, role='EDITOR')

    def client_of(self, user=None):
        client = APIClient()
        if user is not None:
            client.force_authenticate(user=user)
        return client

    def members_url(self, playlist=None):
        return f'/api/playlists/{(playlist or self.playlist).id}/members/'

    def member_url(self, user, playlist=None):
        return f'/api/playlists/{(playlist or self.playlist).id}/members/{user.id}/'

    def role_of(self, user, playlist=None):
        row = PlaylistMember.objects.filter(playlist=playlist or self.playlist, user=user).first()
        return row.role if row else None

    # ---- the list

    def test_the_list_has_the_owner_first_then_the_editors_then_the_viewers(self):
        res = self.client_of(self.owner).get(self.members_url())

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual([(m['user_name'], m['role']) for m in res.data], [('Owner', 'OWNER'), ('Editor', 'EDITOR'), ('Viewer', 'VIEWER')])

    def test_members_with_the_same_role_are_listed_oldest_first(self):
        second_editor = User.objects.create_user(email='editor2@42.fr', password='Password123!', display_name='Second Editor', is_email_verified=True)
        PlaylistMember.objects.create(playlist=self.playlist, user=second_editor, role='EDITOR')

        res = self.client_of(self.owner).get(self.members_url())

        self.assertEqual([m['user_name'] for m in res.data], ['Owner', 'Editor', 'Second Editor', 'Viewer'])

    def test_an_id_written_in_capital_letters_is_the_same_user(self):
        shout = lambda user: f'/api/playlists/{self.playlist.id}/members/{str(user.id).upper()}/'

        change = self.client_of(self.owner).patch(shout(self.owner), {'role': 'VIEWER'})
        remove = self.client_of(self.owner).delete(shout(self.owner))
        leave = self.client_of(self.viewer).delete(shout(self.viewer))

        self.assertEqual(change.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(remove.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(leave.status_code, status.HTTP_200_OK)
        self.assertEqual(leave.data['message'], 'You left the playlist.')

    def test_a_row_has_the_fields_of_a_member(self):
        res = self.client_of(self.owner).get(self.members_url())

        self.assertEqual(set(res.data[0].keys()), {'id', 'user', 'user_name', 'user_avatar', 'user_is_premium', 'role', 'joined_at'})
        self.assertEqual(str(res.data[0]['user']), str(self.owner.id))

    def test_a_member_with_a_picture_shows_it_and_one_without_shows_null(self):
        self.editor.avatar_url = 'https://example.com/editor.png'
        self.editor.save(update_fields=['avatar_url'])

        res = self.client_of(self.owner).get(self.members_url())

        pictures = {m['user_name']: m['user_avatar'] for m in res.data}
        self.assertEqual(pictures['Editor'], 'https://example.com/editor.png')
        self.assertIsNone(pictures['Owner'])

    def test_the_creator_is_in_the_list_even_with_no_row(self):
        lonely = Playlist.objects.create(title='Made in the shell', creator=self.owner, is_public=True)
        PlaylistMember.objects.create(playlist=lonely, user=self.editor, role='EDITOR')

        res = self.client_of(self.owner).get(self.members_url(lonely))

        self.assertEqual([(m['user_name'], m['role']) for m in res.data], [('Owner', 'OWNER'), ('Editor', 'EDITOR')])
        self.assertIsNone(res.data[0]['id'])
        self.assertEqual(PlaylistMember.objects.filter(playlist=lonely).count(), 1, 'a GET writes nothing')

    def test_a_row_of_the_creator_that_says_another_role_is_shown_as_owner(self):
        PlaylistMember.objects.filter(playlist=self.playlist, user=self.owner).update(role='EDITOR')

        res = self.client_of(self.owner).get(self.members_url())

        self.assertEqual(res.data[0]['role'], 'OWNER')
        self.assertEqual(len(res.data), 3)

    def test_anybody_who_can_see_the_playlist_can_list_its_members(self):
        for user in (self.stranger, self.viewer, self.editor):
            self.assertEqual(self.client_of(user).get(self.members_url()).status_code, status.HTTP_200_OK, user.email)

    def test_a_stranger_gets_a_404_for_the_members_of_a_private_playlist(self):
        res = self.client_of(self.stranger).get(self.members_url(self.private))

        self.assertEqual(res.status_code, status.HTTP_404_NOT_FOUND)
        self.assertEqual(self.client_of(self.editor).get(self.members_url(self.private)).status_code, status.HTTP_200_OK)

    def test_the_list_needs_a_login_and_a_playlist_that_exists(self):
        self.assertEqual(self.client_of().get(self.members_url()).status_code, status.HTTP_401_UNAUTHORIZED)
        res = self.client_of(self.owner).get('/api/playlists/6a2f41a3-c0f3-4e8f-9d3a-1f4f2f8f2a11/members/')
        self.assertEqual(res.status_code, status.HTTP_404_NOT_FOUND)

    # ---- the invitation (the POST that was already there)

    def test_the_owner_cannot_be_invited_again_and_keeps_the_role_owner(self):
        res = self.client_of(self.owner).post(self.members_url(), {'user_id': str(self.owner.id), 'role': 'VIEWER'})

        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(res.data['error'], 'The owner is already in the playlist.')
        self.assertEqual(self.role_of(self.owner), 'OWNER')

    def test_an_invitation_still_adds_a_member_and_a_guest_cannot_invite(self):
        befriend(self.owner, self.stranger)  # only a friend can be added (gap G25)
        ok = self.client_of(self.owner).post(self.members_url(), {'user_id': str(self.stranger.id), 'role': 'VIEWER'})
        no = self.client_of(self.editor).post(self.members_url(), {'user_id': str(self.stranger.id), 'role': 'EDITOR'})

        self.assertEqual(ok.status_code, status.HTTP_200_OK)
        self.assertEqual(self.role_of(self.stranger), 'VIEWER')
        self.assertEqual(no.status_code, status.HTTP_403_FORBIDDEN)

    # ---- change a role

    def test_the_owner_changes_a_role_and_gets_the_member_back(self):
        res = self.client_of(self.owner).patch(self.member_url(self.editor), {'role': 'VIEWER'})

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual((str(res.data['user']), res.data['role']), (str(self.editor.id), 'VIEWER'))
        self.assertEqual(self.role_of(self.editor), 'VIEWER')
        self.client_of(self.owner).patch(self.member_url(self.editor), {'role': 'EDITOR'})
        self.assertEqual(self.role_of(self.editor), 'EDITOR')

    def test_only_the_owner_can_change_a_role(self):
        for user in (self.editor, self.viewer, self.stranger):
            res = self.client_of(user).patch(self.member_url(self.viewer), {'role': 'EDITOR'})
            self.assertEqual(res.status_code, status.HTTP_403_FORBIDDEN, user.email)
            self.assertEqual(res.data['error'], 'Only the playlist creator can change roles.')
        self.assertEqual(self.role_of(self.viewer), 'VIEWER')

    def test_a_role_that_is_not_editor_or_viewer_is_a_400(self):
        for body in ({'role': 'OWNER'}, {'role': 'ADMIN'}, {}):
            res = self.client_of(self.owner).patch(self.member_url(self.editor), body)
            self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST, body)
        self.assertEqual(self.role_of(self.editor), 'EDITOR')

    def test_the_role_of_the_owner_cannot_be_changed(self):
        res = self.client_of(self.owner).patch(self.member_url(self.owner), {'role': 'VIEWER'})

        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(res.data['error'], 'The role of the owner cannot be changed.')
        self.assertEqual(self.role_of(self.owner), 'OWNER')

    def test_the_role_of_somebody_who_is_not_a_member_is_a_404(self):
        res = self.client_of(self.owner).patch(self.member_url(self.stranger), {'role': 'VIEWER'})

        self.assertEqual(res.status_code, status.HTTP_404_NOT_FOUND)
        self.assertIsNone(self.role_of(self.stranger))

    def test_a_viewer_who_becomes_editor_can_edit_a_licensed_playlist(self):
        licensed = Playlist.objects.create(title='Licensed', creator=self.owner, is_public=True, requires_license=True)
        PlaylistMember.objects.create(playlist=licensed, user=self.owner, role='OWNER')
        PlaylistMember.objects.create(playlist=licensed, user=self.viewer, role='VIEWER')
        add = lambda: self.client_of(self.viewer).post(f'/api/playlists/{licensed.id}/tracks/', {'track_id': 'x', 'title': 'X', 'artist': 'Y'})
        self.assertEqual(add().status_code, status.HTTP_403_FORBIDDEN)
        self.client_of(self.owner).patch(self.member_url(self.viewer, licensed), {'role': 'EDITOR'})
        self.assertEqual(add().status_code, status.HTTP_201_CREATED)

    # ---- remove a member

    def test_the_owner_removes_a_member(self):
        res = self.client_of(self.owner).delete(self.member_url(self.editor))

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['message'], 'Editor removed from the playlist.')
        self.assertIsNone(self.role_of(self.editor))
        names = [m['user_name'] for m in self.client_of(self.owner).get(self.members_url()).data]
        self.assertEqual(names, ['Owner', 'Viewer'])

    def test_a_member_can_leave(self):
        res = self.client_of(self.viewer).delete(self.member_url(self.viewer))

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['message'], 'You left the playlist.')
        self.assertIsNone(self.role_of(self.viewer))

    def test_somebody_who_left_a_private_playlist_cannot_see_it_any_more(self):
        self.client_of(self.editor).delete(self.member_url(self.editor, self.private))

        self.assertEqual(self.client_of(self.editor).get(f'/api/playlists/{self.private.id}/').status_code, status.HTTP_404_NOT_FOUND)
        self.assertEqual(self.client_of(self.editor).get(f'/api/playlists/{self.private.id}/tracks/').status_code, status.HTTP_404_NOT_FOUND)

    def test_a_member_cannot_remove_another_member_and_a_stranger_cannot_either(self):
        for user in (self.editor, self.stranger):
            res = self.client_of(user).delete(self.member_url(self.viewer))
            self.assertEqual(res.status_code, status.HTTP_403_FORBIDDEN, user.email)
            self.assertEqual(res.data['error'], 'Only the playlist creator can remove other members.')
        self.assertEqual(self.role_of(self.viewer), 'VIEWER')

    def test_a_stranger_cannot_even_see_a_private_playlist_to_remove_from_it(self):
        res = self.client_of(self.stranger).delete(self.member_url(self.editor, self.private))

        self.assertEqual(res.status_code, status.HTTP_404_NOT_FOUND)
        self.assertEqual(self.role_of(self.editor, self.private), 'EDITOR')

    def test_the_owner_cannot_be_removed_not_even_by_the_owner(self):
        res = self.client_of(self.owner).delete(self.member_url(self.owner))

        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(res.data['error'], 'The owner cannot be removed from the playlist.')
        self.assertEqual(self.role_of(self.owner), 'OWNER')

    def test_removing_somebody_who_is_not_a_member_is_a_404(self):
        res = self.client_of(self.owner).delete(self.member_url(self.stranger))

        self.assertEqual(res.status_code, status.HTTP_404_NOT_FOUND)

    def test_a_removed_editor_cannot_edit_a_licensed_playlist_any_more(self):
        licensed = Playlist.objects.create(title='Licensed', creator=self.owner, is_public=True, requires_license=True)
        PlaylistMember.objects.create(playlist=licensed, user=self.owner, role='OWNER')
        PlaylistMember.objects.create(playlist=licensed, user=self.editor, role='EDITOR')
        add = lambda: self.client_of(self.editor).post(f'/api/playlists/{licensed.id}/tracks/', {'track_id': 'x', 'title': 'X', 'artist': 'Y'})
        self.assertEqual(add().status_code, status.HTTP_201_CREATED)

        self.client_of(self.owner).delete(self.member_url(self.editor, licensed))

        self.assertEqual(add().status_code, status.HTTP_403_FORBIDDEN)

    def test_the_address_of_a_member_needs_a_login_and_a_user_id_that_looks_like_one(self):
        self.assertEqual(self.client_of().delete(self.member_url(self.editor)).status_code, status.HTTP_401_UNAUTHORIZED)
        res = self.client_of(self.owner).delete(f'/api/playlists/{self.playlist.id}/members/not-an-id/')
        self.assertEqual(res.status_code, status.HTTP_404_NOT_FOUND)

    def test_other_methods_on_a_member_are_refused(self):
        for method in ('get', 'post', 'put'):
            res = getattr(self.client_of(self.owner), method)(self.member_url(self.editor))
            self.assertEqual(res.status_code, status.HTTP_405_METHOD_NOT_ALLOWED, method)

    # ---- my_role and members_count

    def test_each_user_sees_their_own_role_in_the_list_of_playlists(self):
        expected = {self.owner: 'OWNER', self.editor: 'EDITOR', self.viewer: 'VIEWER', self.stranger: None}
        for user, role in expected.items():
            res = self.client_of(user).get('/api/playlists/')
            row = next(p for p in res.data if p['id'] == str(self.playlist.id))
            self.assertEqual(row['my_role'], role, user.email)
            self.assertEqual(row['members_count'], 3, user.email)

    def test_the_detail_and_the_update_say_it_too(self):
        detail = self.client_of(self.editor).get(f'/api/playlists/{self.playlist.id}/')
        self.assertEqual((detail.data['my_role'], detail.data['members_count']), ('EDITOR', 3))

    def test_a_new_playlist_has_one_member_and_the_creator_is_the_owner(self):
        res = self.client_of(self.stranger).post('/api/playlists/', {'title': 'Brand new', 'is_public': True})

        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        self.assertEqual((res.data['my_role'], res.data['members_count']), ('OWNER', 1))

    def test_a_creator_with_no_row_is_the_owner_and_is_counted(self):
        lonely = Playlist.objects.create(title='Made in the shell', creator=self.owner, is_public=True)
        PlaylistMember.objects.create(playlist=lonely, user=self.editor, role='EDITOR')

        row = next(p for p in self.client_of(self.owner).get('/api/playlists/').data if p['id'] == str(lonely.id))

        self.assertEqual((row['my_role'], row['members_count']), ('OWNER', 2))

    def test_the_count_follows_an_invitation_and_a_removal(self):
        owner = self.client_of(self.owner)
        count = lambda: owner.get(f'/api/playlists/{self.playlist.id}/').data['members_count']
        self.assertEqual(count(), 3)

        befriend(self.owner, self.stranger)  # only a friend can be added (gap G25)
        owner.post(self.members_url(), {'user_id': str(self.stranger.id), 'role': 'VIEWER'})
        self.assertEqual(count(), 4)
        owner.delete(self.member_url(self.stranger))
        self.assertEqual(count(), 3)

    def test_the_serializer_used_without_a_request_has_no_role_but_has_the_count(self):
        from apps.playlists.serializers import PlaylistSerializer

        data = PlaylistSerializer(self.playlist).data

        self.assertIsNone(data['my_role'])
        self.assertEqual(data['members_count'], 3)

    def test_a_playlist_that_nobody_joined_counts_only_its_creator(self):
        alone = Playlist.objects.create(title='Alone', creator=self.owner, is_public=True)

        row = next(p for p in self.client_of(self.owner).get('/api/playlists/').data if p['id'] == str(alone.id))

        self.assertEqual(row['members_count'], 1)

    # ---- Swagger

    def test_swagger_shows_the_new_calls_and_fields(self):
        schema = self.client_of(self.owner).get('/api/schema/?format=json').data

        members = schema['paths']['/api/playlists/{playlist_id}/members/']
        self.assertIn('get', members)
        self.assertIn('post', members)
        member = schema['paths']['/api/playlists/{playlist_id}/members/{user_id}/']
        self.assertIn('patch', member)
        self.assertIn('delete', member)
        fields = schema['components']['schemas']['Playlist']['properties']
        self.assertIn('my_role', fields)
        self.assertIn('members_count', fields)


class PlaylistTrackAddedByNameTests(TestCase):
    """Gap G10 (mini phase 5.3): the songs of a playlist said who added them only as an id
    (`added_by`). They say `added_by_name` now, in the list of songs, in the playlist, in
    the answer of an add and in the message of the socket, with no query per song."""

    def setUp(self):
        self.owner = User.objects.create_user(email='owner@42.fr', password='Password123!', display_name='Owner', is_email_verified=True)
        self.editor = User.objects.create_user(email='editor@42.fr', password='Password123!', display_name='Editor', is_email_verified=True)
        self.playlist = Playlist.objects.create(title='Shared Set', creator=self.owner, is_public=True)
        PlaylistTrack.objects.create(playlist=self.playlist, track_id='1', title='By owner', artist='A', position=1000.0, added_by=self.owner)
        PlaylistTrack.objects.create(playlist=self.playlist, track_id='2', title='By editor', artist='A', position=2000.0, added_by=self.editor)
        PlaylistTrack.objects.create(playlist=self.playlist, track_id='3', title='By nobody', artist='A', position=3000.0, added_by=None)

    def client_of(self, user):
        client = APIClient()
        client.force_authenticate(user=user)
        return client

    def tracks(self):
        return self.client_of(self.owner).get(f'/api/playlists/{self.playlist.id}/tracks/')

    def names(self, rows):
        return {row['title']: row['added_by_name'] for row in rows}

    def more_songs(self, how_many):
        start = self.playlist.tracks.count()
        for number in range(start, start + how_many):
            PlaylistTrack.objects.create(playlist=self.playlist, track_id=f'm{number}', title=f'More {number}', artist='A', position=1000.0 * (number + 1), added_by=self.editor)

    def queries(self, call):
        with CaptureQueriesContext(connection) as queries:
            call()
        return len(queries)

    def test_the_list_of_songs_says_who_added_each_one(self):
        self.assertEqual(self.names(self.tracks().data), {'By owner': 'Owner', 'By editor': 'Editor', 'By nobody': None})

    def test_a_row_has_the_new_field_next_to_added_by(self):
        row = self.tracks().data[0]

        self.assertEqual(
            set(row.keys()),
            {'id', 'track_id', 'title', 'artist', 'album_art_url', 'preview_audio_url', 'duration_sec',
             'position', 'added_by', 'added_by_name', 'added_at'},
        )

    def test_the_playlist_and_its_detail_have_the_names_too(self):
        detail = self.client_of(self.owner).get(f'/api/playlists/{self.playlist.id}/')
        listed = self.client_of(self.owner).get('/api/playlists/')
        in_list = next(p for p in listed.data if p['id'] == str(self.playlist.id))

        expected = {'By owner': 'Owner', 'By editor': 'Editor', 'By nobody': None}
        self.assertEqual(self.names(detail.data['tracks']), expected)
        self.assertEqual(self.names(in_list['tracks']), expected)
        self.assertEqual(detail.data['tracks'], self.tracks().data)

    def test_the_answer_of_an_add_has_the_name_of_who_added(self):
        res = self.client_of(self.editor).post(f'/api/playlists/{self.playlist.id}/tracks/', {'track_id': '9', 'title': 'New one', 'artist': 'B'})

        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        self.assertEqual(res.data['added_by_name'], 'Editor')

    def test_a_song_whose_account_is_gone_is_still_listed_with_a_null_name(self):
        self.editor.delete()

        rows = {row['title']: row for row in self.tracks().data}

        self.assertEqual(len(rows), 3)
        self.assertIsNone(rows['By editor']['added_by'])
        self.assertIsNone(rows['By editor']['added_by_name'])

    def test_the_name_is_the_one_of_today(self):
        self.owner.display_name = 'Owner Renamed'
        self.owner.save(update_fields=['display_name'])

        self.assertEqual(self.names(self.tracks().data)['By owner'], 'Owner Renamed')

    def test_the_message_of_the_socket_has_the_names_in_plain_json(self):
        from apps.playlists.services import get_serialized_playlist_tracks

        rows = get_serialized_playlist_tracks(self.playlist.id)

        self.assertEqual(self.names(rows), {'By owner': 'Owner', 'By editor': 'Editor', 'By nobody': None})
        self.assertIsInstance(rows[0]['added_by'], str)

    def test_the_message_of_the_socket_is_one_query_whatever_the_number_of_songs(self):
        from apps.playlists.services import get_serialized_playlist_tracks

        self.more_songs(8)

        with self.assertNumQueries(1):
            get_serialized_playlist_tracks(self.playlist.id)

    def test_the_list_of_songs_costs_the_same_with_3_songs_or_30(self):
        client = self.client_of(self.owner)
        url = f'/api/playlists/{self.playlist.id}/tracks/'
        before = self.queries(lambda: client.get(url))

        self.more_songs(27)

        self.assertEqual(self.queries(lambda: client.get(url)), before)

    def test_the_detail_costs_the_same_with_3_songs_or_30(self):
        client = self.client_of(self.owner)
        url = f'/api/playlists/{self.playlist.id}/'
        before = self.queries(lambda: client.get(url))

        self.more_songs(27)

        self.assertEqual(self.queries(lambda: client.get(url)), before)

    def test_an_update_costs_the_same_with_3_songs_or_30_and_gives_the_names(self):
        client = self.client_of(self.owner)
        url = f'/api/playlists/{self.playlist.id}/'
        answer = client.patch(url, {'title': 'Renamed'}, format='json')
        self.assertEqual(self.names(answer.data['tracks']), {'By owner': 'Owner', 'By editor': 'Editor', 'By nobody': None})
        before = self.queries(lambda: client.patch(url, {'title': 'Renamed again'}, format='json'))

        self.more_songs(27)

        self.assertEqual(self.queries(lambda: client.patch(url, {'title': 'And again'}, format='json')), before)

    def test_the_list_of_playlists_costs_the_same_with_3_songs_or_30(self):
        client = self.client_of(self.owner)
        before = self.queries(lambda: client.get('/api/playlists/'))

        self.more_songs(27)

        self.assertEqual(self.queries(lambda: client.get('/api/playlists/')), before)

    def test_the_calls_about_members_do_not_load_the_songs(self):
        self.more_songs(5)
        client = self.client_of(self.owner)

        with CaptureQueriesContext(connection) as queries:
            client.get(f'/api/playlists/{self.playlist.id}/members/')

        self.assertFalse([q for q in queries if 'playlists_playlisttrack' in q['sql']])


class OnlyTheCreatorChangesAPlaylistTests(TestCase):
    """Gap G1 (mini phase 5.17): anybody who could see a playlist could also change it and delete
    it (`PUT`, `PATCH`, `DELETE`). Now only the creator can: an editor, a viewer and a stranger who
    sees a public playlist get a 403 with a sentence, and somebody who cannot see a private one
    still gets a 404 (the answer does not tell that it exists)."""

    CHANGE = 'Only the playlist creator can change this playlist.'
    DELETE = 'Only the playlist creator can delete this playlist.'

    def setUp(self):
        # Premium: the license and the editors are Premium only (core/plans.py); test_premium.py has the Free side.
        make = lambda name: User.objects.create_user(email=f'{name}@42.fr', password='Password123!', display_name=name.title(), is_email_verified=True, plan='PREMIUM')
        self.owner, self.editor, self.viewer, self.stranger = make('owner'), make('editor'), make('viewer'), make('stranger')
        self.playlist = Playlist.objects.create(title='Mine', description='Old words', creator=self.owner, is_public=True, requires_license=True)
        PlaylistMember.objects.create(playlist=self.playlist, user=self.owner, role='OWNER')
        PlaylistMember.objects.create(playlist=self.playlist, user=self.editor, role='EDITOR')
        PlaylistMember.objects.create(playlist=self.playlist, user=self.viewer, role='VIEWER')
        self.private = Playlist.objects.create(title='Secret', creator=self.owner, is_public=False)
        PlaylistMember.objects.create(playlist=self.private, user=self.owner, role='OWNER')
        PlaylistMember.objects.create(playlist=self.private, user=self.editor, role='EDITOR')
        self.url = f'/api/playlists/{self.playlist.id}/'
        self.private_url = f'/api/playlists/{self.private.id}/'
        self.body = {'title': 'Renamed', 'description': 'New words', 'is_public': False, 'requires_license': False}

    def client_of(self, user=None):
        client = APIClient()
        if user is not None:
            client.force_authenticate(user=user)
        return client

    def others(self):
        return [self.editor, self.viewer, self.stranger]

    def settings_of(self, playlist):
        playlist.refresh_from_db()
        return (playlist.title, playlist.description, playlist.is_public, playlist.requires_license, playlist.version)

    # ---- the creator

    def test_the_creator_can_change_one_setting_with_patch(self):
        res = self.client_of(self.owner).patch(self.url, {'title': 'Renamed'}, format='json')

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['title'], 'Renamed')
        self.playlist.refresh_from_db()
        self.assertEqual(self.playlist.title, 'Renamed')

    def test_the_creator_can_change_everything_with_put(self):
        res = self.client_of(self.owner).put(self.url, self.body, format='json')

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(self.settings_of(self.playlist)[:4], ('Renamed', 'New words', False, False))

    def test_the_creator_can_delete_the_playlist(self):
        res = self.client_of(self.owner).delete(self.url)

        self.assertEqual(res.status_code, status.HTTP_204_NO_CONTENT)
        self.assertFalse(Playlist.objects.filter(id=self.playlist.id).exists())

    # ---- the others

    def test_an_editor_a_viewer_and_a_stranger_cannot_change_the_settings(self):
        before = self.settings_of(self.playlist)
        for user in self.others():
            for call, body in ((self.client_of(user).patch, {'title': 'Hacked'}), (self.client_of(user).put, self.body)):
                res = call(self.url, body, format='json')
                self.assertEqual(res.status_code, status.HTTP_403_FORBIDDEN, user.email)
                self.assertEqual(res.data['detail'], self.CHANGE, user.email)

        self.assertEqual(self.settings_of(self.playlist), before)

    def test_an_editor_a_viewer_and_a_stranger_cannot_delete_the_playlist(self):
        for user in self.others():
            res = self.client_of(user).delete(self.url)

            self.assertEqual(res.status_code, status.HTTP_403_FORBIDDEN, user.email)
            self.assertEqual(res.data['detail'], self.DELETE, user.email)

        self.assertTrue(Playlist.objects.filter(id=self.playlist.id).exists())

    def test_the_songs_and_the_people_stay_when_a_delete_is_refused(self):
        PlaylistTrack.objects.create(playlist=self.playlist, track_id='1', title='Song', artist='Artist', position=1000.0, added_by=self.owner)

        self.client_of(self.editor).delete(self.url)

        self.assertEqual(self.playlist.tracks.count(), 1)
        self.assertEqual(self.playlist.members.count(), 3)

    def test_a_refused_change_does_not_touch_the_version_or_the_time(self):
        updated = Playlist.objects.get(id=self.playlist.id).updated_at

        self.client_of(self.editor).patch(self.url, {'title': 'Hacked'}, format='json')

        self.playlist.refresh_from_db()
        self.assertEqual(self.playlist.updated_at, updated)
        self.assertEqual(self.playlist.version, 1)

    # ---- who cannot see it, and who is not logged in

    def test_somebody_who_cannot_see_a_private_playlist_still_gets_a_404(self):
        client = self.client_of(self.stranger)

        for call, body in ((client.patch, {'title': 'Hacked'}), (client.put, self.body), (client.delete, None)):
            res = call(self.private_url, body, format='json') if body else call(self.private_url)
            self.assertEqual(res.status_code, status.HTTP_404_NOT_FOUND)

        self.assertTrue(Playlist.objects.filter(id=self.private.id, title='Secret').exists())

    def test_an_editor_of_a_private_playlist_is_refused_with_a_403_like_everybody_who_sees_it(self):
        res = self.client_of(self.editor).patch(self.private_url, {'title': 'Hacked'}, format='json')

        self.assertEqual(res.status_code, status.HTTP_403_FORBIDDEN)

    def test_no_login_is_a_401(self):
        client = self.client_of()

        self.assertEqual(client.patch(self.url, {'title': 'Hacked'}, format='json').status_code, status.HTTP_401_UNAUTHORIZED)
        self.assertEqual(client.delete(self.url).status_code, status.HTTP_401_UNAUTHORIZED)

    def test_a_playlist_that_does_not_exist_is_a_404_for_the_creator_too(self):
        url = '/api/playlists/00000000-0000-0000-0000-000000000000/'
        client = self.client_of(self.owner)

        self.assertEqual(client.patch(url, {'title': 'x'}, format='json').status_code, status.HTTP_404_NOT_FOUND)
        self.assertEqual(client.delete(url).status_code, status.HTTP_404_NOT_FOUND)

    # ---- the rest does not change

    def test_everybody_who_can_see_it_can_still_read_it(self):
        for user in [self.owner, *self.others()]:
            client = self.client_of(user)

            self.assertEqual(client.get(self.url).status_code, status.HTTP_200_OK, user.email)
            self.assertEqual(client.options(self.url).status_code, status.HTTP_200_OK, user.email)
            self.assertEqual(client.head(self.url).status_code, status.HTTP_200_OK, user.email)

    def test_the_list_still_shows_the_playlist_to_the_others(self):
        res = self.client_of(self.stranger).get('/api/playlists/')

        self.assertIn(str(self.playlist.id), [row['id'] for row in res.data])

    def test_an_editor_still_adds_a_song_and_the_viewer_still_cannot(self):
        song = {'track_id': '9', 'title': 'Song', 'artist': 'Artist', 'duration_sec': 100}

        added = self.client_of(self.editor).post(f'/api/playlists/{self.playlist.id}/tracks/', song, format='json')
        refused = self.client_of(self.viewer).post(f'/api/playlists/{self.playlist.id}/tracks/', {**song, 'track_id': '10'}, format='json')

        self.assertEqual(added.status_code, status.HTTP_201_CREATED)
        self.assertEqual(refused.status_code, status.HTTP_403_FORBIDDEN)

    def test_the_calls_about_members_keep_their_own_rules_and_sentences(self):
        invited = self.client_of(self.editor).post(f'/api/playlists/{self.playlist.id}/members/', {'user_id': str(self.stranger.id), 'role': 'VIEWER'}, format='json')
        changed = self.client_of(self.editor).patch(f'/api/playlists/{self.playlist.id}/members/{self.viewer.id}/', {'role': 'EDITOR'}, format='json')
        left = self.client_of(self.viewer).delete(f'/api/playlists/{self.playlist.id}/members/{self.viewer.id}/')

        self.assertEqual(invited.data['error'], 'Only the playlist creator can invite members.')
        self.assertEqual(changed.data['error'], 'Only the playlist creator can change roles.')
        self.assertEqual(left.status_code, status.HTTP_200_OK)

    def test_the_creator_still_invites_and_changes_a_role(self):
        befriend(self.owner, self.stranger)  # only a friend can be added (gap G25)
        client = self.client_of(self.owner)

        invited = client.post(f'/api/playlists/{self.playlist.id}/members/', {'user_id': str(self.stranger.id), 'role': 'VIEWER'}, format='json')
        changed = client.patch(f'/api/playlists/{self.playlist.id}/members/{self.viewer.id}/', {'role': 'EDITOR'}, format='json')

        self.assertEqual(invited.status_code, status.HTTP_200_OK)
        self.assertEqual(changed.status_code, status.HTTP_200_OK)


class ModelsAndMigrationsAgreeTests(TestCase):
    """The columns of the tests come from the migrations, so a model that was changed
    without a migration (for example `max_length=1000` written in `models.py` only) would
    pass every test above and still be a 500 on the real database. This test fails then."""

    def test_no_model_of_events_or_playlists_is_waiting_for_a_migration(self):
        # `check=True` makes `makemigrations` exit with an error when it has something to do.
        call_command('makemigrations', 'events', 'playlists', check=True, dry_run=True, verbosity=0)


class OnlyFriendsInAPlaylistTests(TestCase):
    """Only a friend of the owner can be put in a playlist (gap G25): before, the owner could put
    anybody there, without being their friend and without their agreement (it showed in their Library)."""

    def setUp(self):
        # Premium: the license and the editors are Premium only (core/plans.py); test_premium.py has the Free side.
        make = lambda name: User.objects.create_user(email=f'{name}@42.fr', password='Password123!', display_name=name.title(), is_email_verified=True, plan='PREMIUM')
        self.owner, self.friend, self.stranger = make('owner'), make('friend'), make('stranger')
        befriend(self.friend, self.owner)
        self.playlist = Playlist.objects.create(title='Mine', creator=self.owner, is_public=False)
        self.client = APIClient()
        self.client.force_authenticate(user=self.owner)

    def add(self, user):
        return self.client.post(f'/api/playlists/{self.playlist.id}/members/', {'user_id': str(user.id), 'role': 'EDITOR'}, format='json')

    def test_a_person_who_is_not_a_friend_cannot_be_added(self):
        res = self.add(self.stranger)

        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(res.data, {'error': 'You can only add your friends.'})
        self.assertFalse(PlaylistMember.objects.filter(playlist=self.playlist, user=self.stranger).exists())

    def test_a_friend_can_be_added_whoever_asked_first(self):
        # The friend sent the request: the friendship counts in both directions.
        res = self.add(self.friend)

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertTrue(PlaylistMember.objects.filter(playlist=self.playlist, user=self.friend, role='EDITOR').exists())

    def test_a_request_that_waits_or_was_refused_is_not_a_friendship(self):
        Friendship.objects.create(sender=self.owner, receiver=self.stranger, status='PENDING')
        waiting = self.add(self.stranger)
        Friendship.objects.filter(receiver=self.stranger).update(status='REJECTED')
        refused = self.add(self.stranger)

        self.assertEqual((waiting.status_code, refused.status_code), (status.HTTP_400_BAD_REQUEST, status.HTTP_400_BAD_REQUEST))
