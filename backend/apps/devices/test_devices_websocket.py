from datetime import timedelta

from asgiref.sync import sync_to_async
from django.contrib.auth import get_user_model
from django.test import TransactionTestCase, override_settings
from django.utils import timezone
from rest_framework.test import APIClient
from rest_framework_simplejwt.tokens import AccessToken

from apps.devices.models import Device, DeviceDelegation
from apps.devices.test_devices import TRACK
from apps.events.test_events_websocket import IN_MEMORY, access_token, connect
from apps.users.models import Friendship

User = get_user_model()

OFFLINE = {'type': 'STATE', 'online': False, 'now_playing': None}
ONLINE = {'type': 'STATE', 'online': True, 'now_playing': None}


def make_user(name):
    return User.objects.create_user(email=f'{name}@42.fr', password='Password123!', display_name=name.title(), is_email_verified=True)


@sync_to_async
def call(user, method, address, body=None):
    """A REST call of [user], from an async test."""
    client = APIClient()
    client.force_authenticate(user=user)
    return getattr(client, method)(address, body, format='json')


@override_settings(CHANNEL_LAYERS=IN_MEMORY)
class DeviceSocketTests(TransactionTestCase):
    """The socket of a device (mini phase 7.2): who may open it, the player, the state,
    the commands, and the end of a control."""

    def setUp(self):
        self.owner = make_user('owner')
        self.friend = make_user('friend')
        self.stranger = make_user('stranger')
        self.friendship = Friendship.objects.create(sender=self.owner, receiver=self.friend, status='ACCEPTED')
        self.device = Device.objects.create(owner=self.owner, client_id='owner-phone-0001', name='Pixel 8')
        DeviceDelegation.objects.create(device=self.device, user=self.friend, scope='FULL')

    def path(self):
        return f'/ws/devices/{self.device.id}/'

    async def listen(self, user):
        """A socket that only listens; its first message is the state of the device."""
        communicator, connected, _ = await connect(self.path(), token=access_token(user))
        self.assertTrue(connected)
        self.assertEqual(await communicator.receive_json_from(timeout=2), await self.state())
        return communicator

    async def play(self):
        """The device itself (its player socket); its first message is the new state."""
        communicator, connected, _ = await connect(self.path(), token=access_token(self.owner), query='player=1')
        self.assertTrue(connected)
        self.assertEqual((await communicator.receive_json_from(timeout=2))['online'], True)
        return communicator

    @sync_to_async
    def state(self):
        device = Device.objects.get(id=self.device.id)
        return {'type': 'STATE', 'online': device.is_online, 'now_playing': device.now_playing}

    @sync_to_async
    def device_now(self):
        return Device.objects.get(id=self.device.id)

    async def expect_closed(self, communicator, code=4404):
        output = await communicator.receive_output(timeout=2)
        self.assertEqual(output, {'type': 'websocket.close', 'code': code})

    # ------------------------------------------------------------------- who may open it
    async def test_no_token_or_a_wrong_one_is_refused_with_4401(self):
        expired = AccessToken.for_user(self.owner)
        expired.set_exp(lifetime=-timedelta(seconds=5))
        for token in [None, 'nope', str(expired)]:
            communicator, connected, code = await connect(self.path(), token=token)
            self.assertFalse(connected, token)
            self.assertEqual(code, 4401, token)
            # Nothing happens after the refusal: no second answer, and the socket did not
            # go on and fail (it waits for the end of the connection).
            self.assertTrue(await communicator.receive_nothing(timeout=0.1), token)
            self.assertFalse(communicator.future.done(), token)

    async def test_a_stranger_or_a_missing_device_is_refused_with_4404(self):
        _, connected, code = await connect(self.path(), token=access_token(self.stranger))
        self.assertEqual((connected, code), (False, 4404))
        for address in ['/ws/devices/6a2f41a3-c0f3-4e8f-9d3a-1f4f2f8f2a11/', '/ws/devices/abc/']:
            _, connected, code = await connect(address, token=access_token(self.owner))
            self.assertEqual((connected, code), (False, 4404), address)

    async def test_only_the_owner_can_be_the_player(self):
        _, connected, code = await connect(self.path(), token=access_token(self.friend), query='player=1')
        self.assertEqual((connected, code), (False, 4404))
        self.assertEqual((await self.device_now()).player_connections, 0)
        player = await self.play()
        await player.disconnect()

    async def test_the_owner_and_a_friend_who_got_it_can_listen(self):
        for user in (self.owner, self.friend):
            communicator = await self.listen(user)
            await communicator.disconnect()
        self.assertEqual((await self.device_now()).player_connections, 0)

    async def test_a_former_friend_cannot_listen(self):
        await sync_to_async(Friendship.objects.filter(id=self.friendship.id).update)(status='REJECTED')
        _, connected, code = await connect(self.path(), token=access_token(self.friend))
        self.assertEqual((connected, code), (False, 4404))

    # ------------------------------------------------------------- the player, the state
    async def test_a_listener_gets_the_state_first(self):
        await sync_to_async(Device.objects.filter(id=self.device.id).update)(now_playing={'track': TRACK, 'playing': False})
        communicator, _, _ = await connect(self.path(), token=access_token(self.friend))
        self.assertEqual(await communicator.receive_json_from(timeout=2),
                         {'type': 'STATE', 'online': False, 'now_playing': {'track': TRACK, 'playing': False}})
        await communicator.disconnect()

    async def test_the_player_makes_the_device_online_then_offline(self):
        friend = await self.listen(self.friend)
        player = await self.play()
        self.assertEqual(await friend.receive_json_from(timeout=2), ONLINE)
        device = await self.device_now()
        self.assertEqual(device.player_connections, 1)
        self.assertLess(timezone.now() - device.last_seen, timedelta(seconds=5))
        await player.disconnect()
        self.assertEqual(await friend.receive_json_from(timeout=2), {**ONLINE, 'online': False})
        self.assertEqual((await self.device_now()).player_connections, 0)
        await friend.disconnect()

    async def test_two_players_keep_the_device_online_until_both_close(self):
        first = await self.play()
        second = await self.play()
        await first.receive_json_from(timeout=2)
        await first.disconnect()
        self.assertEqual(await second.receive_json_from(timeout=2), ONLINE)
        self.assertEqual((await self.device_now()).player_connections, 1)
        await second.disconnect()
        self.assertEqual((await self.device_now()).player_connections, 0)

    async def test_the_count_of_players_never_goes_under_zero(self):
        player = await self.play()
        await sync_to_async(Device.objects.filter(id=self.device.id).update)(player_connections=0)
        await player.disconnect()
        self.assertEqual((await self.device_now()).player_connections, 0)

    async def test_the_state_of_the_player_is_kept_and_shared(self):
        friend = await self.listen(self.friend)
        player = await self.play()
        await friend.receive_json_from(timeout=2)
        await sync_to_async(Device.objects.filter(id=self.device.id).update)(last_seen=timezone.now() - timedelta(seconds=30))
        await player.send_json_to({'action': 'state', 'now_playing': {'track': TRACK, 'playing': True}})
        expected = {'type': 'STATE', 'online': True, 'now_playing': {'track': TRACK, 'playing': True}}
        self.assertEqual(await friend.receive_json_from(timeout=2), expected)
        self.assertEqual(await player.receive_json_from(timeout=2), expected)
        device = await self.device_now()
        self.assertEqual(device.now_playing, {'track': TRACK, 'playing': True})
        self.assertLess(timezone.now() - device.last_seen, timedelta(seconds=5))
        # Nothing plays any more.
        await player.send_json_to({'action': 'state', 'now_playing': {'track': None, 'playing': False}})
        self.assertEqual((await friend.receive_json_from(timeout=2))['now_playing'], {'track': None, 'playing': False})
        await player.disconnect()
        await friend.disconnect()

    async def test_a_wrong_state_or_the_state_of_a_listener_is_ignored(self):
        friend = await self.listen(self.friend)
        player = await self.play()
        await friend.receive_json_from(timeout=2)
        await friend.send_json_to({'action': 'state', 'now_playing': {'track': TRACK, 'playing': True}})
        for wrong in [{'track': {**TRACK, 'preview_audio_url': 'https://evil.example/a.mp3'}, 'playing': True},
                      {'track': TRACK}, {'playing': 'yes please'}, None, 'playing']:
            await player.send_json_to({'action': 'state', 'now_playing': wrong})
        await player.send_to(text_data='not json')
        await player.send_json_to(['a', 'list'])
        self.assertTrue(await friend.receive_nothing(timeout=0.3))
        self.assertTrue(await player.receive_nothing(timeout=0.1))
        self.assertIsNone((await self.device_now()).now_playing)
        await player.disconnect()
        await friend.disconnect()

    async def test_ping_gets_pong_and_the_ping_of_the_player_keeps_it_online(self):
        player = await self.play()
        friend = await self.listen(self.friend)
        old = timezone.now() - timedelta(seconds=60)
        await sync_to_async(Device.objects.filter(id=self.device.id).update)(last_seen=old)
        await friend.send_json_to({'action': 'ping'})
        self.assertEqual(await friend.receive_json_from(timeout=2), {'action': 'pong'})
        self.assertEqual((await self.device_now()).last_seen, old)
        await player.send_json_to({'action': 'ping'})
        self.assertEqual(await player.receive_json_from(timeout=2), {'action': 'pong'})
        self.assertLess(timezone.now() - (await self.device_now()).last_seen, timedelta(seconds=5))
        await player.disconnect()
        await friend.disconnect()

    # ------------------------------------------------------------------- the commands
    async def test_a_command_reaches_the_player_only(self):
        player = await self.play()
        friend = await self.listen(self.friend)
        response = await call(self.friend, 'post', f'/api/devices/{self.device.id}/command/', {'action': 'play_track', 'track': TRACK})
        self.assertEqual(response.status_code, 202)
        self.assertEqual(await player.receive_json_from(timeout=2), {
            'type': 'COMMAND', 'action': 'play_track', 'track': TRACK,
            'by': {'id': str(self.friend.id), 'display_name': 'Friend'},
        })
        response = await call(self.owner, 'post', f'/api/devices/{self.device.id}/command/', {'action': 'pause'})
        self.assertEqual(response.status_code, 202)
        self.assertEqual(await player.receive_json_from(timeout=2), {
            'type': 'COMMAND', 'action': 'pause', 'track': None, 'by': {'id': str(self.owner.id), 'display_name': 'Owner'},
        })
        self.assertTrue(await friend.receive_nothing(timeout=0.3))
        await player.disconnect()
        await friend.disconnect()

    async def test_after_the_player_closes_a_command_is_409(self):
        player = await self.play()
        await player.disconnect()
        response = await call(self.friend, 'post', f'/api/devices/{self.device.id}/command/', {'action': 'pause'})
        self.assertEqual(response.status_code, 409)

    # --------------------------------------------------------------- the end of a control
    async def test_a_revoke_closes_the_sockets_of_that_friend_only(self):
        friend = await self.listen(self.friend)
        owner = await self.listen(self.owner)
        response = await call(self.owner, 'delete', f'/api/devices/{self.device.id}/delegate/{self.friend.id}/')
        self.assertEqual(response.status_code, 204)
        self.assertEqual(await friend.receive_json_from(timeout=2), {'type': 'REVOKED'})
        await self.expect_closed(friend)
        self.assertTrue(await owner.receive_nothing(timeout=0.3))
        await owner.disconnect()

    async def test_an_ended_friendship_closes_the_sockets_of_the_friend(self):
        friend = await self.listen(self.friend)
        await sync_to_async(Friendship.objects.filter(id=self.friendship.id).delete)()
        self.assertEqual(await friend.receive_json_from(timeout=2), {'type': 'REVOKED'})
        await self.expect_closed(friend)

    async def test_removing_the_device_closes_every_socket(self):
        player = await self.play()
        friend = await self.listen(self.friend)
        response = await call(self.owner, 'delete', f'/api/devices/{self.device.id}/')
        self.assertEqual(response.status_code, 204)
        for communicator in (player, friend):
            self.assertEqual(await communicator.receive_json_from(timeout=2), {'type': 'REMOVED'})
            await self.expect_closed(communicator)
        self.assertFalse(await sync_to_async(Device.objects.filter(id=self.device.id).exists)())
