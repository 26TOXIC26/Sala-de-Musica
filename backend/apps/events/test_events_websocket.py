import asyncio
import json
from datetime import datetime, timedelta, timezone as dt_timezone
from unittest.mock import patch

import msgpack
from asgiref.sync import sync_to_async
from channels.testing import WebsocketCommunicator
from django.contrib.auth import get_user_model
from django.test import TransactionTestCase, override_settings
from rest_framework.test import APIClient
from rest_framework_simplejwt.tokens import AccessToken, RefreshToken

from apps.events import playback
from apps.events.consumers import EventConsumer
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


async def drain_playback(communicator):
    """Reads the first message of an event socket: the clock of the room says what plays now."""
    message = json.loads(await communicator.receive_from())
    assert message['type'] == 'PLAYBACK', message
    return message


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
        await drain_playback(communicator)
        await communicator.send_to(text_data=json.dumps({'action': 'ping'}))
        answer = json.loads(await communicator.receive_from())
        self.assertEqual(answer['action'], 'pong')
        # The time of the server comes with the pong: a phone checks its clock against it.
        self.assertIsInstance(answer['server_time'], int)
        await communicator.disconnect()

    async def test_a_suggestion_reaches_the_listeners_of_that_event_only(self):
        other = await sync_to_async(EventRoom.objects.create)(title='Other room', creator=self.host, is_public=True)
        listening, ok1, _ = await connect(self.path(self.public), token=access_token(self.guest))
        elsewhere, ok2, _ = await connect(self.path(other), token=access_token(self.guest))
        self.assertTrue(ok1 and ok2)
        await drain_playback(listening)
        await drain_playback(elsewhere)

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
        await drain_playback(listening)

        client = APIClient()
        client.force_authenticate(user=self.host)
        # A Deezer id: the phones can play it (a song with no preview and no Deezer id cannot start the room).
        suggested = await sync_to_async(client.post)(
            f'/api/events/{self.event.id}/tracks/',
            {'track_id': '3135556', 'title': 'Around the World', 'artist': 'Daft Punk', 'duration_sec': 240},
        )
        self.assertEqual(suggested.status_code, 201)
        message = json.loads(await listening.receive_from())
        self.assertEqual(message['type'], 'QUEUE_UPDATED')
        self.assertEqual(message['queue'][0]['title'], 'Around the World')
        self.assertEqual(message['queue'][0]['added_by'], str(self.host.id))
        # The room waited for its first song: the clock starts it, and the listener is told.
        started = await drain_playback(listening)
        self.assertEqual(started['track']['title'], 'Around the World')

        voted = await sync_to_async(client.post)(
            f'/api/events/{self.event.id}/tracks/{suggested.data["id"]}/vote/', {'value': 1},
        )
        self.assertEqual(voted.status_code, 200)
        message = json.loads(await listening.receive_from())
        self.assertEqual(message['queue'][0]['score'], 1)
        await listening.disconnect()


class Sleeper:
    """A wait that the test finishes by hand: the consumer asks it instead of `asyncio.sleep`."""

    def __init__(self):
        self.waits = []

    async def __call__(self, seconds):
        future = asyncio.get_running_loop().create_future()
        self.waits.append((seconds, future))
        await future

    def release(self):
        for _, future in self.waits:
            if not future.done():
                future.set_result(None)

    async def until_asked(self, count):
        for _ in range(200):
            if len(self.waits) >= count:
                return
            await asyncio.sleep(0.01)
        raise AssertionError(f'{count} waits were expected, there are {len(self.waits)}')


class TheClock:
    """The time of the server in a test: the test moves it."""

    def __init__(self, moment):
        self.moment = moment

    def __call__(self):
        return self.moment


@override_settings(CHANNEL_LAYERS=IN_MEMORY)
class EventClockSocketTests(TransactionTestCase):
    """The socket of a room keeps every phone on the clock of the room (`apps/events/playback.py`): the
    first message says what plays now, and each time the song changes every listener gets the next one."""

    def setUp(self):
        self.host = User.objects.create_user(email='host@42.fr', password='Password123!', display_name='Host', is_email_verified=True)
        self.alice = User.objects.create_user(email='alice@42.fr', password='Password123!', display_name='Alice', is_email_verified=True)
        self.bob = User.objects.create_user(email='bob@42.fr', password='Password123!', display_name='Bob', is_email_verified=True)
        self.start = datetime(2026, 11, 20, 17, tzinfo=dt_timezone.utc)
        # The room started 10 seconds ago and lasts an hour.
        self.clock = TheClock(self.start + timedelta(seconds=10))
        self.event = EventRoom.objects.create(
            title='Rooftop', creator=self.host, is_public=True,
            time_window_start=self.start, time_window_end=self.start + timedelta(hours=1))
        for title, score in (('First', 5), ('Second', 1)):
            EventTrack.objects.create(
                event=self.event, track_id=title, title=title, artist='Artist', score=score,
                preview_audio_url='https://cdn.test/p.mp3', added_by=self.host)
        self.sleeper = Sleeper()
        patches = [
            patch('apps.events.playback.now', self.clock),
            patch.object(EventConsumer, 'sleep', staticmethod(self.sleeper)),
        ]
        for started in patches:
            started.start()
            self.addCleanup(started.stop)

    def path(self):
        return f'/ws/events/{self.event.id}/'

    async def listener(self, user):
        communicator, connected, _ = await connect(self.path(), token=access_token(user))
        self.assertTrue(connected)
        return communicator

    async def test_the_first_message_says_what_plays_now_and_since_when(self):
        communicator = await self.listener(self.alice)

        message = await drain_playback(communicator)

        self.assertEqual(message['status'], 'LIVE')
        self.assertEqual(message['track']['title'], 'First')
        self.assertEqual(message['position_ms'], 10000)
        self.assertEqual(message['started_at'], playback.millis(self.start))
        self.assertEqual(message['server_time'], playback.millis(self.clock.moment))
        await communicator.disconnect()

    async def test_two_listeners_hear_the_same_song_at_the_same_moment(self):
        alice = await self.listener(self.alice)
        bob = await self.listener(self.bob)

        first, second = await drain_playback(alice), await drain_playback(bob)

        self.assertEqual(first['track']['id'], second['track']['id'])
        self.assertEqual(first['started_at'], second['started_at'])
        await alice.disconnect()
        await bob.disconnect()

    async def test_the_phone_is_asked_to_wait_until_the_song_ends(self):
        communicator = await self.listener(self.alice)
        await drain_playback(communicator)
        await self.sleeper.until_asked(1)

        # The song started 10 seconds ago: 20 seconds to go (and a little more, so the clock has moved).
        self.assertAlmostEqual(self.sleeper.waits[0][0], 20.05, places=2)
        await communicator.disconnect()

    async def test_when_the_song_ends_every_listener_gets_the_next_one(self):
        alice = await self.listener(self.alice)
        bob = await self.listener(self.bob)
        await drain_playback(alice)
        await drain_playback(bob)
        await self.sleeper.until_asked(2)

        self.clock.moment = self.start + timedelta(seconds=30)
        self.sleeper.release()
        one, other = await drain_playback(alice), await drain_playback(bob)

        for message in (one, other):
            self.assertEqual(message['track']['title'], 'Second')
            self.assertEqual(message['started_at'], playback.millis(self.start + timedelta(seconds=30)))
            self.assertEqual(message['position_ms'], 0)
        self.assertEqual(one['track']['id'], other['track']['id'])
        await alice.disconnect()
        await bob.disconnect()

    async def test_the_list_starts_again_and_the_room_goes_on_until_the_end(self):
        communicator = await self.listener(self.alice)
        await drain_playback(communicator)
        titles = []
        for step in (1, 2, 3):
            await self.sleeper.until_asked(step)
            self.clock.moment = self.start + timedelta(seconds=30 * step)
            self.sleeper.waits[step - 1][1].set_result(None)
            titles.append((await drain_playback(communicator))['track']['title'])

        self.assertEqual(titles, ['Second', 'First', 'Second'])
        await communicator.disconnect()

    async def test_the_end_of_the_room_is_told(self):
        communicator = await self.listener(self.alice)
        await drain_playback(communicator)
        await self.sleeper.until_asked(1)

        self.clock.moment = self.start + timedelta(hours=1)
        self.sleeper.release()
        message = await drain_playback(communicator)

        self.assertEqual(message['status'], 'ENDED')
        self.assertIsNone(message['track'])
        await communicator.disconnect()

    async def test_a_room_that_did_not_start_says_when_the_clock_will_speak(self):
        self.clock.moment = self.start - timedelta(minutes=5)
        communicator = await self.listener(self.alice)

        message = await drain_playback(communicator)
        await self.sleeper.until_asked(1)

        self.assertEqual(message['status'], 'UPCOMING')
        self.assertIsNone(message['track'])
        # The wait is long (5 minutes), but never longer than the limit: the phone corrects its clock.
        self.assertEqual(self.sleeper.waits[0][0], 25.0)
        await communicator.disconnect()

    async def test_a_phone_that_came_back_can_ask_what_plays_now(self):
        communicator = await self.listener(self.alice)
        await drain_playback(communicator)
        self.clock.moment = self.start + timedelta(seconds=75)

        await communicator.send_to(text_data=json.dumps({'action': 'sync'}))
        message = await drain_playback(communicator)

        self.assertEqual(message['track']['title'], 'First')
        self.assertEqual(message['position_ms'], 15000)
        await communicator.disconnect()

    async def test_the_pong_has_the_time_of_the_server(self):
        communicator = await self.listener(self.alice)
        await drain_playback(communicator)

        await communicator.send_to(text_data=json.dumps({'action': 'ping'}))
        answer = json.loads(await communicator.receive_from())

        self.assertEqual(answer, {'action': 'pong', 'server_time': playback.millis(self.clock.moment)})
        await communicator.disconnect()

    async def test_a_room_that_waited_starts_when_the_first_song_is_suggested_and_everybody_is_told(self):
        empty = await sync_to_async(EventRoom.objects.create)(title='Empty', creator=self.host, is_public=True)
        communicator, connected, _ = await connect(f'/ws/events/{empty.id}/', token=access_token(self.alice))
        self.assertTrue(connected)
        waiting = await drain_playback(communicator)
        self.assertEqual((waiting['status'], waiting['track']), ('LIVE', None))

        client = APIClient()
        client.force_authenticate(user=self.host)
        response = await sync_to_async(client.post)(
            f'/api/events/{empty.id}/tracks/',
            {'track_id': '3135556', 'title': 'Around the World', 'artist': 'Daft Punk'},
        )
        self.assertEqual(response.status_code, 201)

        self.assertEqual(json.loads(await communicator.receive_from())['type'], 'QUEUE_UPDATED')
        started = await drain_playback(communicator)
        self.assertEqual(started['track']['title'], 'Around the World')
        await communicator.disconnect()

    async def test_the_waiting_stops_with_the_socket(self):
        communicator = await self.listener(self.alice)
        await drain_playback(communicator)
        await self.sleeper.until_asked(1)

        await communicator.disconnect()
        await asyncio.sleep(0.05)

        # The task that waited for the end of the song was cancelled: nothing keeps running.
        self.assertTrue(all(future.cancelled() for _, future in self.sleeper.waits))

    async def test_a_refused_socket_gets_no_clock(self):
        private = await sync_to_async(EventRoom.objects.create)(title='Private', creator=self.host, is_public=False)
        communicator, connected, code = await connect(f'/ws/events/{private.id}/', token=access_token(self.bob))

        self.assertFalse(connected)
        self.assertEqual(code, 4404)
        self.assertEqual(self.sleeper.waits, [])
