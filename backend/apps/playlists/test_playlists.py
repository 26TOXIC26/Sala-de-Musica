from django.core.management import call_command
from django.test import TestCase
from django.contrib.auth import get_user_model
from rest_framework.test import APIClient
from rest_framework import status
from apps.playlists.models import Playlist, PlaylistMember, PlaylistTrack
from apps.playlists.services import calculate_fractional_position, reorder_playlist_track_atomic, ConcurrentConflictError

User = get_user_model()

class PlaylistEditorTests(TestCase):
    def setUp(self):
        self.user = User.objects.create_user(email='dj@42.fr', password='Password123!', display_name='DJ 42', is_email_verified=True)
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

        # 3. Creator invites Guest as EDITOR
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

        # 2. Creator invites spectator with EDITOR role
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
             'duration_sec', 'position', 'added_by', 'added_at'},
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


class ModelsAndMigrationsAgreeTests(TestCase):
    """The columns of the tests come from the migrations, so a model that was changed
    without a migration (for example `max_length=1000` written in `models.py` only) would
    pass every test above and still be a 500 on the real database. This test fails then."""

    def test_no_model_of_events_or_playlists_is_waiting_for_a_migration(self):
        # `check=True` makes `makemigrations` exit with an error when it has something to do.
        call_command('makemigrations', 'events', 'playlists', check=True, dry_run=True, verbosity=0)

