from django.test import TestCase
from django.contrib.auth import get_user_model
from rest_framework.test import APIClient
from rest_framework import status
from apps.playlists.models import Playlist, PlaylistTrack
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
