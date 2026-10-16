from django.test import TestCase
from django.contrib.auth import get_user_model
from rest_framework.test import APIClient
from rest_framework import status
from unittest.mock import patch

User = get_user_model()

class MusicSearchTests(TestCase):
    def setUp(self):
        self.user = User.objects.create_user(
            email='musicfan@42.fr',
            password='Password123!',
            display_name='Music Fan',
            is_email_verified=True
        )
        self.client = APIClient()
        self.client.force_authenticate(user=self.user)

    @patch('apps.music.services.requests.get')
    def test_deezer_music_search_and_metadata_normalization(self, mock_get):
        mock_get.return_value.status_code = 200
        mock_get.return_value.json.return_value = {
            'data': [
                {
                    'id': 123456,
                    'title': 'One More Time',
                    'artist': {'name': 'Daft Punk'},
                    'album': {'title': 'Discovery', 'cover_medium': 'https://example.com/cover.jpg'},
                    'duration': 320,
                    'preview': 'https://example.com/preview.mp3'
                }
            ]
        }

        res = self.client.get('/api/music/search/?q=daft+punk&limit=5')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(len(res.data), 1)

        track = res.data[0]
        self.assertEqual(track['track_id'], '123456')
        self.assertEqual(track['title'], 'One More Time')
        self.assertEqual(track['artist'], 'Daft Punk')
        self.assertEqual(track['album'], 'Discovery')
        self.assertEqual(track['album_art_url'], 'https://example.com/cover.jpg')
        self.assertEqual(track['duration_sec'], 320)
        self.assertEqual(track['preview_audio_url'], 'https://example.com/preview.mp3')

    def test_music_search_requires_authentication(self):
        unauth_client = APIClient()
        res = unauth_client.get('/api/music/search/?q=queen')
        self.assertEqual(res.status_code, status.HTTP_401_UNAUTHORIZED)
