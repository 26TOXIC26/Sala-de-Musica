from django.test import TestCase
from django.contrib.auth import get_user_model
from rest_framework.test import APIClient
from rest_framework import status
from unittest.mock import patch

import requests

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


class MusicServiceDownTests(TestCase):
    """When Deezer fails, the search says so (gap G22): before, it answered 200 with no songs, and
    the app said *No songs found* while Deezer was down. And `limit` is checked."""

    def setUp(self):
        self.client = APIClient()
        self.client.force_authenticate(user=User.objects.create_user(
            email='listener@42.fr', password='Password123!', display_name='Listener', is_email_verified=True,
        ))

    def search(self, limit=None):
        address = '/api/music/search/?q=daft+punk' + ('' if limit is None else f'&limit={limit}')
        return self.client.get(address)

    def assert_unavailable(self, res):
        self.assertEqual(res.status_code, status.HTTP_503_SERVICE_UNAVAILABLE)
        self.assertEqual(res.data, {'error': 'The music service is not available.'})

    @patch('apps.music.services.requests.get', side_effect=requests.ConnectionError('no network'))
    def test_deezer_cannot_be_reached(self, mock_get):
        self.assert_unavailable(self.search())

    @patch('apps.music.services.requests.get', side_effect=requests.Timeout('5 seconds'))
    def test_deezer_is_too_slow(self, mock_get):
        self.assert_unavailable(self.search())

    @patch('apps.music.services.requests.get')
    def test_deezer_answers_an_error(self, mock_get):
        mock_get.return_value.status_code = 500
        self.assert_unavailable(self.search())

    @patch('apps.music.services.requests.get')
    def test_deezer_answers_200_with_an_error_inside(self, mock_get):
        # Deezer tells a quota this way.
        mock_get.return_value.status_code = 200
        mock_get.return_value.json.return_value = {'error': {'type': 'Exception', 'message': 'Quota limit exceeded', 'code': 4}}
        self.assert_unavailable(self.search())

    @patch('apps.music.services.requests.get')
    def test_deezer_answers_something_that_is_not_json(self, mock_get):
        mock_get.return_value.status_code = 200
        mock_get.return_value.json.side_effect = ValueError('not JSON')
        self.assert_unavailable(self.search())

    @patch('apps.music.services.requests.get')
    def test_limit_is_a_whole_number_from_1_to_50(self, mock_get):
        mock_get.return_value.status_code = 200
        mock_get.return_value.json.return_value = {'data': []}

        for wrong in ('abc', '3.5', '0', '-1', '51', ''):
            res = self.search(wrong)
            self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST, wrong)
            self.assertEqual(res.data, {'error': 'limit must be a whole number from 1 to 50.'}, wrong)
        mock_get.assert_not_called()

        for good, asked in (('1', 1), ('50', 50), (None, 20)):
            self.assertEqual(self.search(good).status_code, status.HTTP_200_OK, good)
            self.assertEqual(mock_get.call_args.kwargs['params']['limit'], asked, good)

    @patch('apps.music.services.requests.get')
    def test_an_empty_text_asks_nothing(self, mock_get):
        res = self.client.get('/api/music/search/?q=%20')

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data, [])
        mock_get.assert_not_called()
