"""
The picture of a user in the answers of the other services (mini phase 8.2): every place that shows a
person has their picture as a full address (`http://<host of the caller>/media/avatars/...`), and the
event and the playlist also give the picture of their creator.

A serializer that is built by hand in a view needs `context={'request': request}`; one that is
forgotten gives only the path (`/media/avatars/x.jpg`), which no phone can load. This file calls every
answer that carries a picture and checks that it is a full address.
"""
import shutil
import tempfile
from io import BytesIO
from unittest.mock import patch

from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.core.files.uploadedfile import SimpleUploadedFile
from django.test import TestCase, override_settings
from PIL import Image
from rest_framework import status
from rest_framework.test import APIClient

from apps.devices.models import Device, DeviceDelegation
from apps.events.models import EventInvite, EventRoom
from apps.playlists.models import Playlist, PlaylistMember
from apps.users.models import Friendship

User = get_user_model()

MEMORY_CACHE = {'default': {'BACKEND': 'django.core.cache.backends.locmem.LocMemCache'}}
FULL = r'^http://testserver/media/avatars/[0-9a-f]{32}\.jpg$'


def a_picture():
    buffer = BytesIO()
    Image.new('RGB', (64, 64), (10, 120, 200)).save(buffer, 'JPEG')
    return SimpleUploadedFile('me.jpg', buffer.getvalue())


class PictureInAnswersTests(TestCase):
    def setUp(self):
        self.media = tempfile.mkdtemp()
        self.settings_override = override_settings(MEDIA_ROOT=self.media, CACHES=MEMORY_CACHE)
        self.settings_override.enable()
        cache.clear()

        def make(name):
            return User.objects.create_user(
                email=f'{name}@42.fr', password='Password123!', display_name=name.title(), is_email_verified=True)

        self.alice, self.bob, self.cara = make('alice'), make('bob'), make('cara')
        # Alice has a picture. Bob and Cara look at it.
        alice_client = APIClient()
        alice_client.force_authenticate(user=self.alice)
        self.picture = alice_client.put('/api/users/me/avatar/', {'avatar': a_picture()}, format='multipart').data['avatar_url']
        self.bob_client = APIClient()
        self.bob_client.force_authenticate(user=self.bob)
        self.alice_client = alice_client

    def tearDown(self):
        self.settings_override.disable()
        shutil.rmtree(self.media, ignore_errors=True)

    def assertFull(self, address, where):
        self.assertRegex(address or '', FULL, where)
        self.assertEqual(address, self.picture, where)

    def befriend(self, one, other, status_='ACCEPTED'):
        return Friendship.objects.create(sender=one, receiver=other, status=status_)

    # ---- the users app

    def test_the_profile_of_a_stranger_and_of_a_friend(self):
        self.assertFull(self.bob_client.get(f'/api/users/{self.alice.id}/').data['avatar_url'], 'stranger')
        self.befriend(self.alice, self.bob)
        res = self.bob_client.get(f'/api/users/{self.alice.id}/')
        self.assertIn('friends_only_bio', res.data)
        self.assertFull(res.data['avatar_url'], 'friend')

    def test_the_own_profile_by_its_id_and_by_me(self):
        self.assertFull(self.alice_client.get(f'/api/users/{self.alice.id}/').data['avatar_url'], 'by id')
        self.assertFull(self.alice_client.get('/api/users/me/').data['avatar_url'], 'me')

    def test_the_search(self):
        res = self.bob_client.get('/api/users/search/', {'q': 'alice'})
        self.assertFull(res.data[0]['avatar_url'], 'search')

    def test_the_friendships(self):
        request = self.befriend(self.alice, self.bob, 'PENDING')
        # Bob received it.
        row = self.bob_client.get('/api/users/friendships/received/').data[0]
        self.assertFull(row['sender_avatar'], 'received')
        # Alice sent it, and Bob's picture is empty: it is `None`, not an empty text.
        row = self.alice_client.get('/api/users/friendships/sent/').data[0]
        self.assertIsNone(row['receiver_avatar'])
        self.assertFull(row['sender_avatar'], 'sent')
        # The list, then the accept.
        row = self.bob_client.get('/api/users/friendships/').data[0]
        self.assertFull(row['sender_avatar'], 'list')
        res = self.bob_client.post(f'/api/users/friendships/{request.id}/accept/')
        self.assertFull(res.data['friendship']['sender_avatar'], 'accept')

    def test_a_friend_request_that_was_just_made(self):
        res = self.alice_client.post('/api/users/friendships/', {'receiver': str(self.cara.id)}, format='json')
        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        self.assertFull(res.data['sender_avatar'], 'new request')

    # ---- the login

    def test_the_login_and_me(self):
        res = APIClient().post('/api/auth/login/', {'email': 'alice@42.fr', 'password': 'Password123!'}, format='json')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertFull(res.data['user']['avatar_url'], 'login')
        self.assertFull(self.alice_client.get('/api/auth/me/').data['avatar_url'], 'auth/me')

    def test_the_change_of_the_password(self):
        res = self.alice_client.post(
            '/api/auth/change-password/', {'old_password': 'Password123!', 'new_password': 'Another123!'}, format='json')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertFull(res.data['user']['avatar_url'], 'change password')

    def google_profile(self, **changes):
        return {'provider_user_id': 'google-1', 'email': 'alice@42.fr', 'name': 'Alice',
                'picture': 'https://example.com/google.jpg', **changes}

    def test_the_google_login_of_a_user_with_a_picture(self):
        with patch('apps.authentication.views.verify_google_token', return_value=self.google_profile()):
            res = APIClient().post('/api/auth/social/', {'provider': 'google', 'token': 'fake'}, format='json')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        # The picture of Google does not replace the photo that the user sent.
        self.assertFull(res.data['user']['avatar_url'], 'google login')

    def test_linking_google_to_a_user_with_a_picture(self):
        with patch('apps.authentication.views.verify_google_token',
                   return_value=self.google_profile(provider_user_id='google-2', email='other@gmail.com')):
            res = self.alice_client.post('/api/auth/social/', {'provider': 'google', 'token': 'fake'}, format='json')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertFull(res.data['user']['avatar_url'], 'link google')

    # ---- the events

    def event(self, **kwargs):
        return EventRoom.objects.create(title='Rooftop', creator=self.alice, **kwargs)

    def test_the_picture_of_the_host_of_an_event(self):
        event = self.event()
        row = self.bob_client.get('/api/events/').data[0]
        self.assertFull(row['creator_avatar'], 'event list')
        self.assertFull(self.bob_client.get(f'/api/events/{event.id}/').data['creator_avatar'], 'event detail')

    def test_the_picture_of_the_host_of_an_invitation(self):
        event = self.event(is_public=False)
        EventInvite.objects.create(event=event, user=self.bob)
        rows = self.bob_client.get('/api/events/invitations/').data
        self.assertFull(rows[0]['creator_avatar'], 'invitation')

    def test_a_host_without_a_picture_has_none(self):
        EventRoom.objects.create(title='Cara room', creator=self.cara)
        rows = {row['creator_name']: row for row in self.bob_client.get('/api/events/').data}
        self.assertIsNone(rows['Cara']['creator_avatar'])

    # ---- the playlists

    def test_the_picture_of_the_creator_of_a_playlist(self):
        playlist = Playlist.objects.create(title='Mix', creator=self.alice)
        self.assertFull(self.bob_client.get('/api/playlists/').data[0]['creator_avatar'], 'playlist list')
        self.assertFull(self.bob_client.get(f'/api/playlists/{playlist.id}/').data['creator_avatar'], 'playlist detail')

    def test_the_pictures_of_the_members_of_a_playlist(self):
        playlist = Playlist.objects.create(title='Mix', creator=self.alice)
        PlaylistMember.objects.create(playlist=playlist, user=self.bob, role='EDITOR')
        rows = {row['user_name']: row for row in self.bob_client.get(f'/api/playlists/{playlist.id}/members/').data}
        self.assertFull(rows['Alice']['user_avatar'], 'members (the owner)')
        self.assertIsNone(rows['Bob']['user_avatar'])
        # A change of the role answers with the member.
        res = self.alice_client.patch(
            f'/api/playlists/{playlist.id}/members/{self.bob.id}/', {'role': 'VIEWER'}, format='json')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertIsNone(res.data['user_avatar'])

    # ---- the devices

    def test_the_pictures_on_the_devices(self):
        self.befriend(self.alice, self.bob)
        device = Device.objects.create(owner=self.alice, client_id='alice-phone', name='Pixel')
        DeviceDelegation.objects.create(device=device, user=self.bob, scope=DeviceDelegation.FULL)
        # Bob sees the owner in "shared with me" and in the detail of the device.
        shared = self.bob_client.get('/api/devices/shared-with-me/').data[0]
        self.assertFull(shared['owner']['avatar_url'], 'shared with me')
        self.assertFull(self.bob_client.get(f'/api/devices/{device.id}/').data['owner']['avatar_url'], 'device (friend)')
        # Alice sees Bob (no picture) in the delegations of her device, and the register answer is full too.
        row = self.alice_client.get('/api/devices/').data[0]
        self.assertIsNone(row['delegations'][0]['user']['avatar_url'])
        res = self.alice_client.post(
            f'/api/devices/{device.id}/delegate/', {'user_id': str(self.bob.id), 'scope': 'PLAYBACK'}, format='json')
        self.assertIsNone(res.data['user']['avatar_url'])
        self.befriend(self.alice, self.cara)
        self.cara_client = APIClient()
        self.cara_client.force_authenticate(user=self.cara)
        cara_device = Device.objects.create(owner=self.cara, client_id='cara-phone', name='Tab')
        DeviceDelegation.objects.create(device=cara_device, user=self.alice, scope=DeviceDelegation.FULL)
        self.assertFull(self.cara_client.get('/api/devices/')  # Cara lists her device: Alice controls it
                        .data[0]['delegations'][0]['user']['avatar_url'], 'delegation of a friend with a picture')

    # ---- the host of the caller

    def test_every_answer_follows_the_host_of_the_caller(self):
        self.event()
        with override_settings(ALLOWED_HOSTS=['*']):
            row = self.bob_client.get('/api/events/', HTTP_HOST='10.0.2.2:8000').data[0]
        self.assertRegex(row['creator_avatar'], r'^http://10\.0\.2\.2:8000/media/avatars/')
