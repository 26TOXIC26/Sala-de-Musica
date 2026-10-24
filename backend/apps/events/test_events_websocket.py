import json
from datetime import timedelta

import msgpack
from asgiref.sync import sync_to_async
from channels.testing import WebsocketCommunicator
from django.contrib.auth import get_user_model
from django.test import TransactionTestCase, override_settings
from rest_framework.test import APIClient
from rest_framework_simplejwt.tokens import AccessToken, RefreshToken

from apps.events.models import EventInvite, EventRoom, EventTrack
from core.asgi import application

User = get_user_model()

# Messages stay inside the test process: no Redis is needed.
IN_MEMORY = {'default': {'BACKEND': 'channels.layers.InMemoryChannelLayer'}}


def access_token(user):
    return str(AccessToken.for_user(user))


async def connect(path, token=None, query=''):
    """Opens a WebSocket on the real ASGI application. Gives (communicator, connected,
    close code or subprotocol)."""
    parts = []
    if token is not None:
        parts.append(f'token={token}')
    if query:
        parts.append(query)
    url = path + ('?' + '&'.join(parts) if parts else '')
    communicator = WebsocketCommunicator(application, url)
    connected, detail = await communicator.connect()
    return communicator, connected, detail


@override_settings(CHANNEL_LAYERS=IN_MEMORY)
class EventWebSocketLoginTests(TransactionTestCase):
    """Gap G3 (mini phase 4.1): the socket of an event needs a login and the right to
    see the event."""

    def setUp(self):
        self.host = User.objects.create_user(email='host@42.fr', password='Password123!', display_name='Host', is_email_verified=True)
        self.guest = User.objects.create_user(email='guest@42.fr', password='Password123!', display_name='Guest', is_email_verified=True)
        self.stranger = User.objects.create_user(email='stranger@42.fr', password='Password123!', display_name='Stranger', is_email_verified=True)
        self.public = EventRoom.objects.create(title='Open Jukebox', creator=self.host, is_public=True)
        self.private = EventRoom.objects.create(title='Private VIP Room', creator=self.host, is_public=False)
        EventInvite.objects.create(event=self.private, user=self.guest)

    def path(self, event):
        return f'/ws/events/{event.id}/'

    # ----------------------------------------------------------- no login, a wrong login
    async def test_no_token_is_refused_with_4401(self):
        communicator, connected, code = await connect(self.path(self.public))
        self.assertFalse(connected)
        self.assertEqual(code, 4401)

    async def test_an_empty_token_is_refused(self):
        _, connected, code = await connect(self.path(self.public), token='')
        self.assertFalse(connected)
        self.assertEqual(code, 4401)

    async def test_a_made_up_token_is_refused(self):
        _, connected, code = await connect(self.path(self.public), token='not-a-token')
        self.assertFalse(connected)
        self.assertEqual(code, 4401)

    async def test_an_expired_token_is_refused(self):
        token = AccessToken.for_user(self.host)
        token.set_exp(lifetime=-timedelta(seconds=5))
        _, connected, code = await connect(self.path(self.public), token=str(token))
        self.assertFalse(connected)
        self.assertEqual(code, 4401)

    async def test_a_refresh_token_is_not_an_access_token(self):
        # (A refresh token is also written in the database: a sync call.)
        refresh = str(await sync_to_async(RefreshToken.for_user)(self.host))
        _, connected, code = await connect(self.path(self.public), token=refresh)
        self.assertFalse(connected)
        self.assertEqual(code, 4401)

    async def test_a_token_signed_with_another_key_is_refused(self):
        import jwt
        from django.conf import settings
        forged = jwt.encode({'user_id': str(self.host.id), 'token_type': 'access', 'exp': 4102444800, 'jti': 'x'}, 'another-key', algorithm='HS256')
        _, connected, code = await connect(self.path(self.public), token=forged)
        self.assertFalse(connected)
        self.assertEqual(code, 4401)

    async def test_the_token_of_a_user_who_is_not_active_is_refused(self):
        token = access_token(self.host)
        await sync_to_async(User.objects.filter(id=self.host.id).update)(is_active=False)
        _, connected, code = await connect(self.path(self.public), token=token)
        self.assertFalse(connected)
        self.assertEqual(code, 4401)

    async def test_the_token_of_a_user_who_was_deleted_is_refused(self):
        token = access_token(self.stranger)
        await sync_to_async(self.stranger.delete)()
        _, connected, code = await connect(self.path(self.public), token=token)
        self.assertFalse(connected)
        self.assertEqual(code, 4401)

    # ----------------------------------------------------------- who can see the event
    async def test_anybody_logged_in_can_listen_to_a_public_event(self):
        communicator, connected, _ = await connect(self.path(self.public), token=access_token(self.stranger))
        self.assertTrue(connected)
        await communicator.disconnect()

    async def test_a_private_event_is_refused_with_4404_to_a_stranger(self):
        _, connected, code = await connect(self.path(self.private), token=access_token(self.stranger))
        self.assertFalse(connected)
        self.assertEqual(code, 4404)

    async def test_a_private_event_is_open_to_the_host(self):
        communicator, connected, _ = await connect(self.path(self.private), token=access_token(self.host))
        self.assertTrue(connected)
        await communicator.disconnect()

    async def test_a_private_event_is_open_to_an_invited_user(self):
        communicator, connected, _ = await connect(self.path(self.private), token=access_token(self.guest))
        self.assertTrue(connected)
        await communicator.disconnect()

    async def test_the_invitation_is_what_opens_it(self):
        token = access_token(self.stranger)
        _, before, _ = await connect(self.path(self.private), token=token)
        self.assertFalse(before)
        await sync_to_async(EventInvite.objects.create)(event=self.private, user=self.stranger)
        communicator, after, _ = await connect(self.path(self.private), token=token)
        self.assertTrue(after)
        await communicator.disconnect()

    async def test_an_event_that_does_not_exist_is_4404(self):
        _, connected, code = await connect('/ws/events/6a2f41a3-c0f3-4e8f-9d3a-1f4f2f8f2a11/', token=access_token(self.host))
        self.assertFalse(connected)
        self.assertEqual(code, 4404)

    async def test_an_id_that_is_not_a_uuid_is_4404_and_not_a_crash(self):
        for bad in ['abc', '12345', 'null']:
            _, connected, code = await connect(f'/ws/events/{bad}/', token=access_token(self.host))
            self.assertFalse(connected, bad)
            self.assertEqual(code, 4404, bad)

    async def test_a_session_cookie_is_not_a_login(self):
        # The old `AuthMiddlewareStack` read the session cookie. The socket now needs the token.
        communicator = WebsocketCommunicator(
            application,
            self.path(self.public),
            headers=[(b'cookie', b'sessionid=abc')],
        )
        connected, code = await communicator.connect()
        self.assertFalse(connected)
        self.assertEqual(code, 4401)

    async def test_the_token_can_have_other_parameters_around_it(self):
        communicator, connected, _ = await connect(self.path(self.public), token=access_token(self.host), query='client=app')
        self.assertTrue(connected)
        await communicator.disconnect()
        communicator, connected, _ = await connect(self.path(self.public), query=f'client=app&token={access_token(self.host)}')
        self.assertTrue(connected)
        await communicator.disconnect()

    # ----------------------------------------------------------- what it still does
    async def test_ping_gets_pong(self):
        communicator, connected, _ = await connect(self.path(self.public), token=access_token(self.guest))
        self.assertTrue(connected)
        await communicator.send_to(text_data=json.dumps({'action': 'ping'}))
        self.assertEqual(json.loads(await communicator.receive_from()), {'action': 'pong'})
        await communicator.disconnect()

    async def test_a_suggestion_reaches_the_listeners_of_that_event_only(self):
        other = await sync_to_async(EventRoom.objects.create)(title='Other room', creator=self.host, is_public=True)
        listening, ok1, _ = await connect(self.path(self.public), token=access_token(self.guest))
        elsewhere, ok2, _ = await connect(self.path(other), token=access_token(self.guest))
        self.assertTrue(ok1 and ok2)

        client = APIClient()
        client.force_authenticate(user=self.host)
        response = await sync_to_async(client.post)(
            f'/api/events/{self.public.id}/tracks/',
            {'track_id': 'song-1', 'title': 'Around the World', 'artist': 'Daft Punk', 'duration_sec': 240},
        )
        self.assertEqual(response.status_code, 201)

        message = json.loads(await listening.receive_from())
        self.assertEqual(message['type'], 'QUEUE_UPDATED')
        self.assertEqual([t['title'] for t in message['queue']], ['Around the World'])
        self.assertTrue(await elsewhere.receive_nothing())
        await listening.disconnect()
        await elsewhere.disconnect()

    async def test_a_refused_socket_hears_nothing(self):
        communicator, connected, _ = await connect(self.path(self.private), token=access_token(self.stranger))
        self.assertFalse(connected)
        client = APIClient()
        client.force_authenticate(user=self.host)
        response = await sync_to_async(client.post)(
            f'/api/events/{self.private.id}/tracks/',
            {'track_id': 'song-1', 'title': 'Secret', 'artist': 'Nobody'},
        )
        self.assertEqual(response.status_code, 201)
        self.assertEqual(await sync_to_async(EventTrack.objects.filter(event=self.private).count)(), 1)
        # The channel layer sent to a group that nobody joined: nothing to receive.
        self.assertTrue(await communicator.receive_nothing())

    async def test_the_queue_for_the_socket_can_be_sent_by_the_channel_layer(self):
        # `added_by` is a UUID object in the serializer, and msgpack (Redis) cannot pack it.
        from apps.events.services import get_serialized_queue
        track = await sync_to_async(EventTrack.objects.create)(
            event=self.public, track_id='t1', title='A', artist='B', added_by=self.host,
        )
        data = await sync_to_async(get_serialized_queue)(self.public.id)

        msgpack.packb({'type': 'queue.update', 'queue': data}, use_bin_type=True)
        self.assertEqual(data[0]['added_by'], str(self.host.id))
        self.assertEqual(data[0]['id'], str(track.id))
        self.assertEqual(data[0]['my_vote'], 0)


class EventWebSocketWithRedisTests(TransactionTestCase):
    """The same flow on the real channel layer of the project (Redis): this is where a
    suggestion answered 500 as soon as somebody listened."""

    def setUp(self):
        self.host = User.objects.create_user(email='host@42.fr', password='Password123!', display_name='Host', is_email_verified=True)
        self.guest = User.objects.create_user(email='guest@42.fr', password='Password123!', display_name='Guest', is_email_verified=True)
        self.event = EventRoom.objects.create(title='Open Jukebox', creator=self.host, is_public=True)

    async def test_a_suggestion_and_a_vote_work_while_somebody_listens(self):
        listening, connected, _ = await connect(f'/ws/events/{self.event.id}/', token=access_token(self.guest))
        self.assertTrue(connected)

        client = APIClient()
        client.force_authenticate(user=self.host)
        suggested = await sync_to_async(client.post)(
            f'/api/events/{self.event.id}/tracks/',
            {'track_id': 'song-1', 'title': 'Around the World', 'artist': 'Daft Punk', 'duration_sec': 240},
        )
        self.assertEqual(suggested.status_code, 201)
        message = json.loads(await listening.receive_from())
        self.assertEqual(message['type'], 'QUEUE_UPDATED')
        self.assertEqual(message['queue'][0]['title'], 'Around the World')
        self.assertEqual(message['queue'][0]['added_by'], str(self.host.id))

        voted = await sync_to_async(client.post)(
            f'/api/events/{self.event.id}/tracks/{suggested.data["id"]}/vote/', {'value': 1},
        )
        self.assertEqual(voted.status_code, 200)
        message = json.loads(await listening.receive_from())
        self.assertEqual(message['queue'][0]['score'], 1)
        await listening.disconnect()
