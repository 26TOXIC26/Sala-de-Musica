import json
from datetime import timedelta

import msgpack
from asgiref.sync import sync_to_async
from django.contrib.auth import get_user_model
from django.test import TransactionTestCase, override_settings
from rest_framework_simplejwt.tokens import AccessToken, RefreshToken

from apps.events.test_events_websocket import IN_MEMORY, access_token, connect
from apps.playlists.models import Playlist, PlaylistMember

User = get_user_model()


@override_settings(CHANNEL_LAYERS=IN_MEMORY)
class PlaylistWebSocketLoginTests(TransactionTestCase):
    """Gap G3 (mini phase 4.1): the socket of a playlist needs a login and the right to
    see the playlist."""

    def setUp(self):
        self.owner = User.objects.create_user(email='owner@42.fr', password='Password123!', display_name='Owner', is_email_verified=True)
        self.member = User.objects.create_user(email='member@42.fr', password='Password123!', display_name='Member', is_email_verified=True)
        self.stranger = User.objects.create_user(email='stranger@42.fr', password='Password123!', display_name='Stranger', is_email_verified=True)
        self.public = Playlist.objects.create(title='Road trip', creator=self.owner, is_public=True)
        self.private = Playlist.objects.create(title='Secret crate', creator=self.owner, is_public=False)
        PlaylistMember.objects.create(playlist=self.private, user=self.owner, role='OWNER')
        PlaylistMember.objects.create(playlist=self.private, user=self.member, role='EDITOR')

    def path(self, playlist):
        return f'/ws/playlists/{playlist.id}/'

    async def test_no_token_is_refused_with_4401(self):
        _, connected, code = await connect(self.path(self.public))
        self.assertFalse(connected)
        self.assertEqual(code, 4401)

    async def test_a_wrong_expired_or_refresh_token_is_refused(self):
        expired = AccessToken.for_user(self.owner)
        expired.set_exp(lifetime=-timedelta(seconds=5))
        refresh = str(await sync_to_async(RefreshToken.for_user)(self.owner))
        for token in ['nope', str(expired), refresh]:
            _, connected, code = await connect(self.path(self.public), token=token)
            self.assertFalse(connected, token[:10])
            self.assertEqual(code, 4401, token[:10])

    async def test_anybody_logged_in_can_listen_to_a_public_playlist(self):
        communicator, connected, _ = await connect(self.path(self.public), token=access_token(self.stranger))
        self.assertTrue(connected)
        await communicator.disconnect()

    async def test_a_private_playlist_is_refused_with_4404_to_a_stranger(self):
        _, connected, code = await connect(self.path(self.private), token=access_token(self.stranger))
        self.assertFalse(connected)
        self.assertEqual(code, 4404)

    async def test_a_private_playlist_is_open_to_its_owner_and_to_a_member(self):
        for user in (self.owner, self.member):
            communicator, connected, _ = await connect(self.path(self.private), token=access_token(user))
            self.assertTrue(connected, user.email)
            await communicator.disconnect()

    async def test_a_private_playlist_is_open_to_its_creator_even_without_a_member_row(self):
        lonely = await sync_to_async(Playlist.objects.create)(title='Lonely', creator=self.stranger, is_public=False)
        communicator, connected, _ = await connect(self.path(lonely), token=access_token(self.stranger))
        self.assertTrue(connected)
        await communicator.disconnect()

    async def test_a_playlist_that_does_not_exist_or_is_not_a_uuid_is_4404(self):
        for address in ['/ws/playlists/6a2f41a3-c0f3-4e8f-9d3a-1f4f2f8f2a11/', '/ws/playlists/abc/']:
            _, connected, code = await connect(address, token=access_token(self.owner))
            self.assertFalse(connected, address)
            self.assertEqual(code, 4404, address)

    async def test_the_changes_of_the_playlist_still_reach_a_listener(self):
        communicator, connected, _ = await connect(self.path(self.public), token=access_token(self.member))
        self.assertTrue(connected)
        from channels.layers import get_channel_layer
        await get_channel_layer().group_send(
            f'playlist_{self.public.id}',
            {'type': 'playlist.synced', 'version': 2, 'tracks': []},
        )
        self.assertEqual(
            json.loads(await communicator.receive_from()),
            {'type': 'PLAYLIST_SYNCED', 'version': 2, 'tracks': []},
        )
        await communicator.disconnect()

    async def test_the_tracks_for_the_socket_can_be_sent_by_the_channel_layer(self):
        # The Redis channel layer packs a message with msgpack, which cannot pack a UUID
        # object. `added_by` of a track is one, unless it goes through JSON first.
        from apps.playlists.models import PlaylistTrack
        from apps.playlists.services import get_serialized_playlist_tracks
        await sync_to_async(PlaylistTrack.objects.create)(
            playlist=self.public, track_id='t1', title='A', artist='B', position=1000.0, added_by=self.member,
        )
        data = await sync_to_async(get_serialized_playlist_tracks)(self.public.id)

        msgpack.packb({'type': 'playlist.synced', 'version': 2, 'tracks': data}, use_bin_type=True)
        self.assertEqual(data[0]['added_by'], str(self.member.id))
        self.assertIsInstance(data[0]['id'], str)


@override_settings(CHANNEL_LAYERS=IN_MEMORY)
class PlaylistWebSocketPingTests(TransactionTestCase):
    """Mini phase 5.13: the app pings the socket of a playlist every 20 seconds and closes a
    connection that stays silent for 50 seconds (the same rule as for an event), so the
    consumer must answer a ping like the one of the events."""

    def setUp(self):
        self.owner = User.objects.create_user(email='owner@42.fr', password='Password123!', display_name='Owner', is_email_verified=True)
        self.playlist = Playlist.objects.create(title='Road trip', creator=self.owner, is_public=True)

    def path(self):
        return f'/ws/playlists/{self.playlist.id}/'

    async def test_ping_gets_pong(self):
        communicator, connected, _ = await connect(self.path(), token=access_token(self.owner))
        self.assertTrue(connected)
        await communicator.send_to(text_data=json.dumps({'action': 'ping'}))
        self.assertEqual(json.loads(await communicator.receive_from()), {'action': 'pong'})
        await communicator.disconnect()

    async def test_anything_else_is_ignored_and_the_connection_stays_open(self):
        communicator, connected, _ = await connect(self.path(), token=access_token(self.owner))
        self.assertTrue(connected)
        for text in ['not json', json.dumps({'action': 'dance'}), json.dumps([1, 2]), json.dumps({'no': 'action'}), 'null']:
            await communicator.send_to(text_data=text)
        await communicator.send_to(bytes_data=b'\x00\x01')
        self.assertTrue(await communicator.receive_nothing())
        # ... and it still answers a ping afterwards, and still gets the changes.
        await communicator.send_to(text_data=json.dumps({'action': 'ping'}))
        self.assertEqual(json.loads(await communicator.receive_from()), {'action': 'pong'})
        from channels.layers import get_channel_layer
        await get_channel_layer().group_send(
            f'playlist_{self.playlist.id}',
            {'type': 'playlist.synced', 'version': 3, 'tracks': []},
        )
        self.assertEqual(
            json.loads(await communicator.receive_from()),
            {'type': 'PLAYLIST_SYNCED', 'version': 3, 'tracks': []},
        )
        await communicator.disconnect()

