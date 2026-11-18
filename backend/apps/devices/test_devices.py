from datetime import timedelta
from io import StringIO
from unittest import mock

from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.core.management import call_command
from django.test import TestCase, override_settings
from django.urls import reverse
from django.utils import timezone
from rest_framework import serializers
from rest_framework.test import APIClient

from apps.audit_logs.models import AuditLog
from apps.authentication.test_throttling import MEMORY_CACHE
from apps.devices.models import Device, DeviceDelegation
from apps.devices.serializers import deezer_address
from apps.devices.services import may_do, role_of
from apps.users.models import Friendship

User = get_user_model()

DEVICES = '/api/devices/'
SHARED = '/api/devices/shared-with-me/'
PREVIEW = 'https://cdnt-preview.dzcdn.net/api/1/1/d/6/b/0/d6bc80aadfa1d7625d59a6620f229371.mp3'
COVER = 'https://cdn-images.dzcdn.net/images/cover/311bba0fc112d15f72c8b5a65f04ba3b/500x500-000000-80-0-0.jpg'
TRACK = {
    'track_id': '3135556', 'title': 'Harder, Better, Faster, Stronger', 'artist': 'Daft Punk',
    'album_art_url': COVER, 'preview_audio_url': PREVIEW, 'duration_sec': 224,
}


def make_user(name):
    return User.objects.create_user(email=f'{name}@42.fr', password='Password123!', display_name=name.title(), is_email_verified=True)


def detail(device):
    return f'{DEVICES}{device.id}/'


def delegate_url(device):
    return f'{DEVICES}{device.id}/delegate/'


def revoke_url(device, user):
    return f'{DEVICES}{device.id}/delegate/{user.id}/'


def command_url(device):
    return f'{DEVICES}{device.id}/command/'


class DevicesTestCase(TestCase):
    """The owner has a phone; `friend` got it with full control; `other` is a friend
    without control; `stranger` is not a friend."""

    def setUp(self):
        self.owner = make_user('owner')
        self.friend = make_user('friend')
        self.other = make_user('other')
        self.stranger = make_user('stranger')
        Friendship.objects.create(sender=self.owner, receiver=self.friend, status='ACCEPTED')
        # The other direction: the friend sent the request, the owner accepted it.
        Friendship.objects.create(sender=self.other, receiver=self.owner, status='ACCEPTED')
        self.phone = Device.objects.create(owner=self.owner, client_id='owner-phone-0001', name='Pixel 8', platform='android', app_version='1.0.0')
        self.delegation = DeviceDelegation.objects.create(device=self.phone, user=self.friend, scope=DeviceDelegation.FULL)
        # What goes to the sockets (the sockets themselves are in test_devices_websocket.py).
        patcher = mock.patch('apps.devices.services._send')
        self.sent = patcher.start()
        self.addCleanup(patcher.stop)

    def client_of(self, user):
        client = APIClient()
        client.force_authenticate(user=user)
        return client

    def messages(self):
        return [(call.args[0], call.args[1]) for call in self.sent.call_args_list]

    def go_online(self, device):
        Device.objects.filter(id=device.id).update(player_connections=1, last_seen=timezone.now())


class OnlineTests(TestCase):
    def setUp(self):
        self.device = Device(owner=make_user('owner'), client_id='owner-phone-0001', name='Pixel 8')

    def test_a_device_is_online_with_an_open_player_heard_in_the_last_70_seconds(self):
        now = timezone.now()
        cases = [
            (0, now, False),
            (1, None, False),
            (1, now, True),
            (2, now - timedelta(seconds=69), True),
            (1, now - timedelta(seconds=71), False),
        ]
        for connections, last_seen, online in cases:
            self.device.player_connections = connections
            self.device.last_seen = last_seen
            self.assertEqual(self.device.is_online, online, (connections, last_seen))

    def test_the_limit_of_70_seconds_is_still_online(self):
        now = timezone.now()
        self.device.player_connections = 1
        self.device.last_seen = now - timedelta(seconds=70)
        with mock.patch('apps.devices.models.timezone.now', return_value=now):
            self.assertTrue(self.device.is_online)


class DeezerAddressTests(TestCase):
    def test_the_addresses_of_deezer_are_allowed(self):
        for address in [PREVIEW, COVER, 'https://e-cdns-images.dzcdn.net/images/cover/x/250x250.jpg',
                        'https://api.deezer.com/album/302127/image', 'https://dzcdn.net/a.mp3', 'https://CDN-IMAGES.DZCDN.NET/x.jpg', '']:
            deezer_address(address)

    def test_other_addresses_are_refused(self):
        for address in ['http://cdnt-preview.dzcdn.net/a.mp3', 'https://evil.example/dzcdn.net/a.mp3',
                        'https://dzcdn.net.evil.example/a.mp3', 'https://evildzcdn.net/a.mp3', 'https://deezer.com.evil.example/',
                        'ftp://cdnt-preview.dzcdn.net/a.mp3']:
            with self.assertRaises(serializers.ValidationError, msg=address):
                deezer_address(address)


class LoginNeededTests(DevicesTestCase):
    def test_every_call_needs_a_login(self):
        client = APIClient()
        calls = [
            ('get', DEVICES), ('post', DEVICES), ('get', SHARED), ('get', detail(self.phone)), ('delete', detail(self.phone)),
            ('post', delegate_url(self.phone)), ('delete', revoke_url(self.phone, self.friend)), ('post', command_url(self.phone)),
        ]
        for method, address in calls:
            self.assertEqual(getattr(client, method)(address).status_code, 401, (method, address))
        self.assertTrue(Device.objects.filter(id=self.phone.id).exists())


class RegisterTests(DevicesTestCase):
    def body(self, **changes):
        return {'client_id': 'browser-abc-1234', 'name': 'Chrome on Linux', 'platform': 'web', 'app_version': '1.0.0', **changes}

    def test_a_new_device_is_201_then_the_same_one_is_updated_with_200(self):
        client = self.client_of(self.friend)
        first = client.post(DEVICES, self.body(), format='json')
        self.assertEqual(first.status_code, 201)
        self.assertEqual(first.data['name'], 'Chrome on Linux')
        self.assertEqual(first.data['platform'], 'web')
        self.assertEqual(first.data['client_id'], 'browser-abc-1234')
        self.assertFalse(first.data['is_online'])
        self.assertEqual(first.data['delegations'], [])
        second = client.post(DEVICES, self.body(name='Firefox on Linux', app_version='1.1.0'), format='json')
        self.assertEqual(second.status_code, 200)
        self.assertEqual(second.data['id'], first.data['id'])
        device = Device.objects.get(owner=self.friend)
        self.assertEqual((device.name, device.app_version), ('Firefox on Linux', '1.1.0'))

    def test_the_platform_and_the_version_may_be_left_out(self):
        response = self.client_of(self.friend).post(DEVICES, {'client_id': 'browser-abc-1234', 'name': 'Phone'}, format='json')
        self.assertEqual(response.status_code, 201)
        self.assertEqual((response.data['platform'], response.data['app_version']), ('', ''))

    def test_an_empty_platform_and_version_are_allowed(self):
        response = self.client_of(self.friend).post(DEVICES, self.body(platform='', app_version=''), format='json')
        self.assertEqual(response.status_code, 201)
        device = Device.objects.get(owner=self.friend)
        self.assertEqual((device.platform, device.app_version), ('', ''))

    def test_the_same_client_id_of_another_user_is_another_device(self):
        self.client_of(self.friend).post(DEVICES, self.body(client_id='owner-phone-0001'), format='json')
        self.assertEqual(Device.objects.filter(client_id='owner-phone-0001').count(), 2)
        self.assertEqual(Device.objects.get(id=self.phone.id).name, 'Pixel 8')

    def test_a_wrong_body_is_400(self):
        client = self.client_of(self.friend)
        for body in [self.body(client_id='short12'), self.body(client_id='has space 1234'), self.body(client_id='x' * 65),
                     self.body(client_id='bad/slash/1234'), self.body(name=''), self.body(name='n' * 101),
                     self.body(platform='p' * 21), self.body(app_version='v' * 21), {'name': 'Phone'}]:
            self.assertEqual(client.post(DEVICES, body, format='json').status_code, 400, body)
        self.assertFalse(Device.objects.filter(owner=self.friend).exists())

    def test_the_longest_and_the_shortest_client_ids_are_allowed(self):
        client = self.client_of(self.friend)
        for client_id in ['a' * 8, 'Z-_9' * 16]:
            self.assertEqual(client.post(DEVICES, self.body(client_id=client_id), format='json').status_code, 201, client_id)

    def test_a_21st_device_replaces_the_one_heard_the_longest_ago(self):
        now = timezone.now()
        devices = [Device.objects.create(owner=self.friend, client_id=f'friend-device-{n:04}', name=f'Device {n}',
                                         last_seen=now - timedelta(minutes=n)) for n in range(19)]
        never_seen = Device.objects.create(owner=self.friend, client_id='friend-never-seen', name='Never seen')
        self.assertEqual(Device.objects.filter(owner=self.friend).count(), 20)
        response = self.client_of(self.friend).post(DEVICES, self.body(), format='json')
        self.assertEqual(response.status_code, 201)
        self.assertEqual(Device.objects.filter(owner=self.friend).count(), 20)
        self.assertFalse(Device.objects.filter(id=never_seen.id).exists())
        self.assertEqual(self.messages(), [(f'device_{never_seen.id}', {'type': 'device.removed'})])
        # The next one replaces the device heard the longest time ago (the new one was heard now).
        Device.objects.filter(id=response.data['id']).update(last_seen=now)
        self.client_of(self.friend).post(DEVICES, self.body(client_id='browser-new-5678'), format='json')
        self.assertTrue(Device.objects.filter(id=response.data['id']).exists())
        self.assertFalse(Device.objects.filter(id=devices[-1].id).exists())
        self.assertTrue(Device.objects.filter(id=devices[-2].id).exists())
        self.assertEqual(Device.objects.filter(owner=self.friend).count(), 20)

    def test_updating_a_device_at_the_limit_removes_nothing(self):
        for n in range(19):
            Device.objects.create(owner=self.owner, client_id=f'owner-device-{n:04}', name=f'Device {n}')
        self.assertEqual(self.client_of(self.owner).post(DEVICES, self.body(client_id='owner-phone-0001'), format='json').status_code, 200)
        self.assertEqual(Device.objects.filter(owner=self.owner).count(), 20)
        self.assertEqual(self.messages(), [])

    def test_under_the_limit_nothing_is_removed(self):
        for n in range(18):
            Device.objects.create(owner=self.owner, client_id=f'owner-device-{n:04}', name=f'Device {n}')
        self.assertEqual(self.client_of(self.owner).post(DEVICES, self.body(), format='json').status_code, 201)
        self.assertEqual(Device.objects.filter(owner=self.owner).count(), 20)
        self.assertEqual(self.messages(), [])


class ListTests(DevicesTestCase):
    def test_my_devices_with_the_friends_who_control_them(self):
        tablet = Device.objects.create(owner=self.owner, client_id='owner-tablet-01', name='iPad Air', platform='ios')
        Device.objects.create(owner=self.friend, client_id='friend-phone-01', name='Friend phone')
        self.go_online(self.phone)
        # A device registered again keeps its place (the order is the first registration).
        self.client_of(self.owner).post(DEVICES, {'client_id': 'owner-phone-0001', 'name': 'Pixel 8', 'platform': 'android',
                                                  'app_version': '1.0.0'}, format='json')
        response = self.client_of(self.owner).get(DEVICES)
        self.assertEqual(response.status_code, 200)
        self.assertEqual([item['name'] for item in response.data], ['Pixel 8', 'iPad Air'])
        phone = response.data[0]
        self.assertEqual(set(phone), {'id', 'client_id', 'name', 'platform', 'app_version', 'is_online', 'last_seen',
                                      'now_playing', 'delegations', 'created_at', 'updated_at'})
        self.assertEqual(set(phone['delegations'][0]), {'user', 'scope', 'created_at', 'updated_at'})
        self.assertTrue(phone['is_online'])
        self.assertEqual(phone['platform'], 'android')
        self.assertEqual(phone['app_version'], '1.0.0')
        self.assertEqual(len(phone['delegations']), 1)
        self.assertEqual(phone['delegations'][0]['scope'], 'FULL')
        self.assertEqual(phone['delegations'][0]['user'], {'id': str(self.friend.id), 'display_name': 'Friend', 'avatar_url': None, 'is_premium': False})
        self.assertEqual(response.data[1]['delegations'], [])
        self.assertFalse(response.data[1]['is_online'])
        self.assertEqual(response.data[1]['id'], str(tablet.id))

    def test_a_friend_does_not_see_my_devices_in_their_own_list(self):
        self.assertEqual(self.client_of(self.friend).get(DEVICES).data, [])


class DetailTests(DevicesTestCase):
    def test_the_owner_gets_the_whole_device(self):
        response = self.client_of(self.owner).get(detail(self.phone))
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.data['client_id'], 'owner-phone-0001')
        self.assertEqual(response.data['delegations'][0]['user']['display_name'], 'Friend')

    def test_a_friend_who_got_it_sees_its_owner_and_their_scope_only(self):
        response = self.client_of(self.friend).get(detail(self.phone))
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.data['id'], str(self.phone.id))
        self.assertEqual(response.data['scope'], 'FULL')
        self.assertEqual(response.data['owner']['display_name'], 'Owner')
        self.assertNotIn('delegations', response.data)
        self.assertNotIn('client_id', response.data)

    def test_somebody_without_control_gets_404(self):
        for user in (self.stranger, self.other):
            self.assertEqual(self.client_of(user).get(detail(self.phone)).status_code, 404, user.email)
        missing = '/api/devices/6a2f41a3-c0f3-4e8f-9d3a-1f4f2f8f2a11/'
        self.assertEqual(self.client_of(self.owner).get(missing).status_code, 404)
        self.assertEqual(self.client_of(self.owner).get('/api/devices/not-a-uuid/').status_code, 404)

    def test_a_friend_who_is_not_a_friend_any_more_gets_404(self):
        # `update` skips the signals: the delegation stays, but the friendship is checked again.
        Friendship.objects.filter(sender=self.owner, receiver=self.friend).update(status='REJECTED')
        self.assertEqual(self.client_of(self.friend).get(detail(self.phone)).status_code, 404)

    def test_the_owner_removes_a_device_and_its_delegations(self):
        response = self.client_of(self.owner).delete(detail(self.phone))
        self.assertEqual(response.status_code, 204)
        self.assertFalse(Device.objects.filter(id=self.phone.id).exists())
        self.assertFalse(DeviceDelegation.objects.exists())
        self.assertEqual(self.messages(), [(f'device_{self.phone.id}', {'type': 'device.removed'})])

    def test_only_the_owner_removes_a_device(self):
        response = self.client_of(self.friend).delete(detail(self.phone))
        self.assertEqual(response.status_code, 403)
        self.assertEqual(response.data, {'error': 'Only the owner can remove a device.'})
        self.assertEqual(self.client_of(self.stranger).delete(detail(self.phone)).status_code, 404)
        self.assertTrue(Device.objects.filter(id=self.phone.id).exists())
        self.assertEqual(self.messages(), [])


class DelegateTests(DevicesTestCase):
    def test_the_owner_gives_the_control_to_a_friend_then_changes_it(self):
        client = self.client_of(self.owner)
        given = client.post(delegate_url(self.phone), {'user_id': str(self.other.id), 'scope': 'PLAYBACK'}, format='json')
        self.assertEqual(given.status_code, 201)
        self.assertEqual(given.data['scope'], 'PLAYBACK')
        self.assertEqual(given.data['user']['id'], str(self.other.id))
        changed = client.post(delegate_url(self.phone), {'user_id': str(self.other.id), 'scope': 'SONGS'}, format='json')
        self.assertEqual(changed.status_code, 200)
        self.assertEqual(DeviceDelegation.objects.get(device=self.phone, user=self.other).scope, 'SONGS')
        self.assertEqual(DeviceDelegation.objects.filter(device=self.phone).count(), 2)

    def test_only_an_accepted_friend_can_get_the_control(self):
        pending = make_user('pending')
        Friendship.objects.create(sender=self.owner, receiver=pending, status='PENDING')
        rejected = make_user('rejected')
        Friendship.objects.create(sender=rejected, receiver=self.owner, status='REJECTED')
        client = self.client_of(self.owner)
        for user_id in [self.stranger.id, pending.id, rejected.id, self.owner.id, '6a2f41a3-c0f3-4e8f-9d3a-1f4f2f8f2a11']:
            response = client.post(delegate_url(self.phone), {'user_id': str(user_id), 'scope': 'FULL'}, format='json')
            self.assertEqual(response.status_code, 400, user_id)
            self.assertEqual(response.data, {'user_id': ['You can give the control only to an accepted friend.']})
        self.assertEqual(DeviceDelegation.objects.count(), 1)

    def test_a_wrong_body_is_400(self):
        client = self.client_of(self.owner)
        for body in [{'user_id': str(self.other.id), 'scope': 'SKIP'}, {'user_id': str(self.other.id)}, {'scope': 'FULL'},
                     {'user_id': 'nope', 'scope': 'FULL'}]:
            self.assertEqual(client.post(delegate_url(self.phone), body, format='json').status_code, 400, body)
        self.assertEqual(DeviceDelegation.objects.count(), 1)

    def test_only_the_owner_gives_the_control(self):
        body = {'user_id': str(self.other.id), 'scope': 'FULL'}
        response = self.client_of(self.friend).post(delegate_url(self.phone), body, format='json')
        self.assertEqual(response.status_code, 403)
        self.assertEqual(response.data, {'error': 'Only the owner can give the control of a device.'})
        self.assertEqual(self.client_of(self.stranger).post(delegate_url(self.phone), body, format='json').status_code, 404)
        self.assertEqual(DeviceDelegation.objects.count(), 1)


class RevokeTests(DevicesTestCase):
    def test_the_owner_takes_the_control_back(self):
        response = self.client_of(self.owner).delete(revoke_url(self.phone, self.friend))
        self.assertEqual(response.status_code, 204)
        self.assertFalse(DeviceDelegation.objects.exists())
        self.assertEqual(self.messages(), [(f'device_{self.phone.id}_user_{self.friend.id}', {'type': 'device.revoked'})])

    def test_the_friend_gives_it_back(self):
        self.assertEqual(self.client_of(self.friend).delete(revoke_url(self.phone, self.friend)).status_code, 204)
        self.assertFalse(DeviceDelegation.objects.exists())

    def test_another_friend_who_controls_it_cannot_revoke_somebody_else(self):
        DeviceDelegation.objects.create(device=self.phone, user=self.other, scope='PLAYBACK')
        response = self.client_of(self.other).delete(revoke_url(self.phone, self.friend))
        self.assertEqual(response.status_code, 403)
        self.assertEqual(response.data, {'error': 'Only the owner, or the friend who has the control, can stop it.'})
        self.assertEqual(DeviceDelegation.objects.count(), 2)
        self.assertEqual(self.messages(), [])

    def test_no_such_delegation_or_no_right_to_see_is_404(self):
        response = self.client_of(self.owner).delete(revoke_url(self.phone, self.other))
        self.assertEqual(response.status_code, 404)
        self.assertEqual(response.data, {'error': 'This person has no control of this device.'})
        self.assertEqual(self.client_of(self.stranger).delete(revoke_url(self.phone, self.friend)).status_code, 404)
        self.assertEqual(DeviceDelegation.objects.count(), 1)
        self.assertEqual(self.messages(), [])


class SharedWithMeTests(DevicesTestCase):
    def test_a_friend_sees_the_devices_they_got(self):
        Device.objects.filter(id=self.phone.id).update(now_playing={'track': TRACK, 'playing': True})
        self.go_online(self.phone)
        other_device = Device.objects.create(owner=self.other, client_id='other-phone-0001', name='Other phone')
        Friendship.objects.create(sender=self.other, receiver=self.friend, status='ACCEPTED')
        DeviceDelegation.objects.create(device=other_device, user=self.friend, scope='PLAYBACK')
        # A changed scope keeps its place (the order is the day of the delegation).
        self.delegation.save()
        response = self.client_of(self.friend).get(SHARED)
        self.assertEqual(response.status_code, 200)
        self.assertEqual([item['name'] for item in response.data], ['Pixel 8', 'Other phone'])
        first = response.data[0]
        self.assertEqual(set(first), {'id', 'name', 'platform', 'is_online', 'last_seen', 'now_playing', 'owner', 'scope', 'created_at'})
        self.assertEqual(first['created_at'][:19], self.delegation.created_at.isoformat()[:19])
        self.assertEqual(first['id'], str(self.phone.id))
        self.assertEqual(first['platform'], 'android')
        self.assertTrue(first['is_online'])
        self.assertEqual(first['now_playing'], {'track': TRACK, 'playing': True})
        self.assertEqual(first['owner'], {'id': str(self.owner.id), 'display_name': 'Owner', 'avatar_url': None, 'is_premium': False})
        self.assertEqual(first['scope'], 'FULL')
        self.assertIsNotNone(first['last_seen'])
        self.assertEqual(response.data[1]['scope'], 'PLAYBACK')
        self.assertFalse(response.data[1]['is_online'])

    def test_my_own_devices_and_the_devices_of_a_former_friend_are_not_listed(self):
        self.assertEqual(self.client_of(self.owner).get(SHARED).data, [])
        Friendship.objects.filter(sender=self.owner, receiver=self.friend).update(status='PENDING')
        self.assertEqual(self.client_of(self.friend).get(SHARED).data, [])


class CommandTests(DevicesTestCase):
    def setUp(self):
        super().setUp()
        self.go_online(self.phone)

    def command(self, user, body):
        return self.client_of(user).post(command_url(self.phone), body, format='json')

    def sent_commands(self):
        return [message for group, message in self.messages() if group == f'device_{self.phone.id}_player']

    def test_the_owner_plays_pauses_and_starts_a_song(self):
        for body in [{'action': 'play'}, {'action': 'pause'}, {'action': 'play_track', 'track': TRACK}]:
            response = self.command(self.owner, body)
            self.assertEqual(response.status_code, 202, body)
            self.assertEqual(response.data, {'status': 'sent'})
        by = {'id': str(self.owner.id), 'display_name': 'Owner'}
        self.assertEqual(self.messages(), [
            (f'device_{self.phone.id}_player', {'type': 'device.command', 'action': 'play', 'track': None, 'by': by}),
            (f'device_{self.phone.id}_player', {'type': 'device.command', 'action': 'pause', 'track': None, 'by': by}),
            (f'device_{self.phone.id}_player', {'type': 'device.command', 'action': 'play_track', 'track': TRACK, 'by': by}),
        ])

    def test_a_song_left_without_a_cover_and_a_length_is_sent_with_the_defaults(self):
        track = {key: TRACK[key] for key in ('track_id', 'title', 'artist', 'preview_audio_url')}
        self.assertEqual(self.command(self.owner, {'action': 'play_track', 'track': track}).status_code, 202)
        self.assertEqual(self.sent_commands()[0]['track'], {**track, 'duration_sec': 0})

    def test_a_song_with_an_empty_cover_and_a_length_of_zero_is_allowed(self):
        track = {**TRACK, 'album_art_url': '', 'duration_sec': 0}
        self.assertEqual(self.command(self.owner, {'action': 'play_track', 'track': track}).status_code, 202)
        self.assertEqual(self.sent_commands()[0]['track'], track)

    def test_the_longest_texts_of_a_song(self):
        long_address = PREVIEW + '?' + 'x' * (1000 - len(PREVIEW) - 1)
        self.assertEqual(len(long_address), 1000)
        longest = {**TRACK, 'track_id': '9' * 100, 'title': 't' * 255, 'artist': 'a' * 255,
                   'preview_audio_url': long_address, 'album_art_url': long_address}
        self.assertEqual(self.command(self.owner, {'action': 'play_track', 'track': longest}).status_code, 202)
        for key, value in [('track_id', '9' * 101), ('title', 't' * 256), ('artist', 'a' * 256),
                           ('preview_audio_url', long_address + 'x'), ('album_art_url', long_address + 'x')]:
            response = self.command(self.owner, {'action': 'play_track', 'track': {**TRACK, key: value}})
            self.assertEqual(response.status_code, 400, key)

    def test_the_song_of_a_play_or_a_pause_is_not_sent(self):
        self.assertEqual(self.command(self.owner, {'action': 'play', 'track': TRACK}).status_code, 202)
        self.assertIsNone(self.sent_commands()[0]['track'])

    def test_each_scope_allows_its_actions_only(self):
        expected = {
            'PLAYBACK': {'play': 202, 'pause': 202, 'play_track': 403},
            'SONGS': {'play': 403, 'pause': 403, 'play_track': 202},
            'FULL': {'play': 202, 'pause': 202, 'play_track': 202},
        }
        for scope, answers in expected.items():
            DeviceDelegation.objects.filter(id=self.delegation.id).update(scope=scope)
            for action, code in answers.items():
                body = {'action': action, 'track': TRACK} if action == 'play_track' else {'action': action}
                response = self.command(self.friend, body)
                self.assertEqual(response.status_code, code, (scope, action))
                if code == 403:
                    self.assertEqual(response.data, {'error': 'Your control of this device does not allow this.'})
        self.assertEqual(len(self.sent_commands()), 6)
        self.assertEqual(self.sent_commands()[0]['by'], {'id': str(self.friend.id), 'display_name': 'Friend'})

    def test_a_device_that_is_not_connected_is_409(self):
        for connections, last_seen in [(0, timezone.now()), (1, timezone.now() - timedelta(minutes=5)), (1, None)]:
            Device.objects.filter(id=self.phone.id).update(player_connections=connections, last_seen=last_seen)
            response = self.command(self.friend, {'action': 'pause'})
            self.assertEqual(response.status_code, 409, (connections, last_seen))
            self.assertEqual(response.data, {'error': 'This device is not connected.'})
        self.assertEqual(self.messages(), [])

    def test_the_scope_is_checked_before_the_connection(self):
        DeviceDelegation.objects.filter(id=self.delegation.id).update(scope='PLAYBACK')
        Device.objects.filter(id=self.phone.id).update(player_connections=0)
        self.assertEqual(self.command(self.friend, {'action': 'play_track', 'track': TRACK}).status_code, 403)

    def test_somebody_without_control_gets_404(self):
        for user in (self.stranger, self.other):
            self.assertEqual(self.command(user, {'action': 'pause'}).status_code, 404, user.email)
        Friendship.objects.filter(sender=self.owner, receiver=self.friend).update(status='REJECTED')
        self.assertEqual(self.command(self.friend, {'action': 'pause'}).status_code, 404)
        self.assertEqual(self.messages(), [])

    def test_a_wrong_command_is_400(self):
        bad_tracks = [
            {**TRACK, 'preview_audio_url': 'https://evil.example/song.mp3'},
            {**TRACK, 'preview_audio_url': 'http://cdnt-preview.dzcdn.net/api/1/1/song.mp3'},
            {**TRACK, 'album_art_url': 'https://evil.example/cover.jpg'},
            {key: value for key, value in TRACK.items() if key != 'title'},
            {key: value for key, value in TRACK.items() if key != 'preview_audio_url'},
            {**TRACK, 'duration_sec': -1},
        ]
        bodies = [{'action': 'skip'}, {}, {'action': 'play_track'}] + [{'action': 'play_track', 'track': track} for track in bad_tracks]
        for body in bodies:
            self.assertEqual(self.command(self.owner, body).status_code, 400, body)
        self.assertEqual(self.command(self.owner, {'action': 'play_track'}).data, {'track': ['play_track needs a song.']})
        response = self.command(self.owner, {'action': 'play_track', 'track': bad_tracks[0]})
        self.assertEqual(response.data, {'track': {'preview_audio_url': ['Only an address of Deezer is allowed.']}})
        self.assertEqual(self.messages(), [])

    @override_settings(CACHES=MEMORY_CACHE)
    def test_at_most_60_commands_a_minute_for_each_user(self):
        cache.clear()
        for n in range(60):
            self.assertEqual(self.command(self.friend, {'action': 'pause'}).status_code, 202, n)
        self.assertEqual(self.command(self.friend, {'action': 'pause'}).status_code, 429)
        # Another user has their own count.
        self.assertEqual(self.command(self.owner, {'action': 'pause'}).status_code, 202)

    def test_a_command_is_in_the_logs_with_the_platform_the_device_and_the_version(self):
        client = self.client_of(self.friend)
        client.post(command_url(self.phone), {'action': 'pause'}, format='json',
                    HTTP_X_CLIENT_PLATFORM='android', HTTP_X_DEVICE_MODEL='Pixel 8', HTTP_X_APP_VERSION='1.0.0')
        row = AuditLog.objects.get(endpoint=command_url(self.phone))
        self.assertEqual((row.platform, row.device_model, row.app_version, row.status_code, row.method),
                         ('android', 'Pixel 8', '1.0.0', 202, 'POST'))
        self.assertEqual(row.user_id, self.friend.id)


class RoleTests(DevicesTestCase):
    def test_the_role_of_each_person(self):
        self.assertEqual(role_of(self.phone, self.owner), 'OWNER')
        self.assertEqual(role_of(self.phone, self.friend), 'FULL')
        self.assertIsNone(role_of(self.phone, self.other))
        self.assertIsNone(role_of(self.phone, self.stranger))
        Friendship.objects.filter(sender=self.owner, receiver=self.friend).update(status='REJECTED')
        self.assertIsNone(role_of(self.phone, self.friend))

    def test_what_each_role_may_do(self):
        expected = {
            'OWNER': {'play', 'pause', 'play_track'},
            'PLAYBACK': {'play', 'pause'},
            'SONGS': {'play_track'},
            'FULL': {'play', 'pause', 'play_track'},
            None: set(),
        }
        for role, actions in expected.items():
            self.assertEqual({a for a in ('play', 'pause', 'play_track', 'skip') if may_do(role, a)}, actions, role)


class FriendshipEndsTests(DevicesTestCase):
    def setUp(self):
        super().setUp()
        # The friend also gave their own phone to the owner.
        self.friend_phone = Device.objects.create(owner=self.friend, client_id='friend-phone-0001', name='Friend phone')
        DeviceDelegation.objects.create(device=self.friend_phone, user=self.owner, scope='PLAYBACK')
        DeviceDelegation.objects.create(device=self.phone, user=self.other, scope='PLAYBACK')

    def revoked(self):
        return sorted(group for group, message in self.messages() if message == {'type': 'device.revoked'})

    def test_a_deleted_friendship_ends_the_delegations_both_ways(self):
        Friendship.objects.get(sender=self.owner, receiver=self.friend).delete()
        self.assertEqual(list(DeviceDelegation.objects.values_list('user__display_name', flat=True)), ['Other'])
        self.assertEqual(self.revoked(), sorted([f'device_{self.phone.id}_user_{self.friend.id}',
                                                 f'device_{self.friend_phone.id}_user_{self.owner.id}']))

    def test_a_rejected_friendship_ends_them_too(self):
        friendship = Friendship.objects.get(sender=self.owner, receiver=self.friend)
        friendship.status = 'REJECTED'
        friendship.save()
        self.assertEqual(DeviceDelegation.objects.count(), 1)
        self.assertEqual(len(self.revoked()), 2)

    def test_another_row_that_still_makes_them_friends_keeps_them(self):
        Friendship.objects.create(sender=self.friend, receiver=self.owner, status='ACCEPTED')
        Friendship.objects.get(sender=self.owner, receiver=self.friend).delete()
        self.assertEqual(DeviceDelegation.objects.count(), 3)
        self.assertEqual(self.revoked(), [])

    def test_a_new_request_or_an_accepted_one_changes_nothing(self):
        request = Friendship.objects.create(sender=self.stranger, receiver=self.owner, status='PENDING')
        request.status = 'ACCEPTED'
        request.save()
        self.assertEqual(DeviceDelegation.objects.count(), 3)
        self.assertEqual(self.messages(), [])


class ModelTests(TestCase):
    def test_the_models_match_their_migrations(self):
        # A changed field without its migration would fail here (and in `makemigrations --check`).
        call_command('makemigrations', 'devices', '--check', '--dry-run', stdout=StringIO())

    def test_the_names_in_the_admin(self):
        owner = make_user('owner')
        device = Device.objects.create(owner=owner, client_id='owner-phone-0001', name='Pixel 8')
        friend = make_user('friend')
        delegation = DeviceDelegation.objects.create(device=device, user=friend, scope='SONGS')
        self.assertEqual(str(device), 'Pixel 8 (Owner)')
        self.assertEqual(str(delegation), 'Pixel 8 -> Friend (SONGS)')


class AddressTests(TestCase):
    def test_the_names_of_the_addresses(self):
        device = '6a2f41a3-c0f3-4e8f-9d3a-1f4f2f8f2a11'
        user = '0b6f7e8a-2d4c-4f3e-9a1b-7c5d3e2f1a00'
        for name, args, address in [
            ('device-list', [], DEVICES),
            ('device-shared-with-me', [], SHARED),
            ('device-detail', [device], f'{DEVICES}{device}/'),
            ('device-delegate', [device], f'{DEVICES}{device}/delegate/'),
            ('device-revoke', [device, user], f'{DEVICES}{device}/delegate/{user}/'),
            ('device-command', [device], f'{DEVICES}{device}/command/'),
        ]:
            self.assertEqual(reverse(name, args=args), address, name)


class SwaggerTests(TestCase):
    def test_the_answers_are_documented(self):
        paths = APIClient().get('/api/schema/', {'format': 'json'}).json()['paths']
        for address, method, codes in [
            ('/api/devices/', 'get', {'200'}),
            ('/api/devices/', 'post', {'200', '201'}),
            ('/api/devices/shared-with-me/', 'get', {'200'}),
            ('/api/devices/{device_id}/', 'get', {'200'}),
            ('/api/devices/{device_id}/', 'delete', {'204'}),
            ('/api/devices/{device_id}/delegate/', 'post', {'200', '201'}),
            ('/api/devices/{device_id}/delegate/{user_id}/', 'delete', {'204'}),
            ('/api/devices/{device_id}/command/', 'post', {'202', '403', '409'}),
        ]:
            self.assertEqual(set(paths[address][method]['responses']), codes, (address, method))
        listing = paths['/api/devices/']['get']['responses']['200']['content']['application/json']['schema']
        self.assertEqual(listing['type'], 'array')

    def test_the_calls_are_documented(self):
        response = APIClient().get('/api/schema/', {'format': 'json'})
        self.assertEqual(response.status_code, 200)
        paths = response.json()['paths']
        for address, methods in [
            ('/api/devices/', {'get', 'post'}),
            ('/api/devices/shared-with-me/', {'get'}),
            ('/api/devices/{device_id}/', {'get', 'delete'}),
            ('/api/devices/{device_id}/delegate/', {'post'}),
            ('/api/devices/{device_id}/delegate/{user_id}/', {'delete'}),
            ('/api/devices/{device_id}/command/', {'post'}),
        ]:
            self.assertIn(address, paths)
            self.assertEqual(set(paths[address]) & {'get', 'post', 'delete', 'put', 'patch'}, methods, address)
            for method in methods:
                self.assertEqual(paths[address][method]['tags'], ['Devices'], (address, method))
