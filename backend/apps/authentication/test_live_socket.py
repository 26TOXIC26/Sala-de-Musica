"""
The heartbeat socket (`ws://host:8000/ws/live/`) that tells the app, live, that the server is there
(bonus VI.4: the red strip *You're offline* and the green *Back online*). It needs no login and
carries nothing but the answer to a ping.
"""
import asyncio
import json
from contextlib import asynccontextmanager
from unittest import mock

from django.test import TransactionTestCase, override_settings

from apps.events.test_events_websocket import IN_MEMORY, connect
from core import live

PING = json.dumps({'action': 'ping'})
PONG = {'action': 'pong'}


@asynccontextmanager
async def open_socket(**kwargs):
    """The heartbeat socket, open for the length of the block."""
    communicator, connected, _ = await connect('/ws/live/', **kwargs)
    assert connected, 'the heartbeat socket must open'
    try:
        yield communicator
    finally:
        await communicator.disconnect()


@override_settings(CHANNEL_LAYERS=IN_MEMORY)
class LiveSocketTests(TransactionTestCase):
    async def test_anybody_connects_without_a_login(self):
        # The strip works on the pages before the login too: no token, and no refusal.
        async with open_socket() as communicator:
            self.assertTrue(await communicator.receive_nothing())

    async def test_a_ping_is_answered_with_a_pong(self):
        async with open_socket() as communicator:
            await communicator.send_to(text_data=PING)

            self.assertEqual(await communicator.receive_json_from(), PONG)

    async def test_every_ping_is_answered_once(self):
        async with open_socket() as communicator:
            for _ in range(3):
                await communicator.send_to(text_data=PING)
                self.assertEqual(await communicator.receive_json_from(), PONG)

            self.assertTrue(await communicator.receive_nothing())

    async def test_a_token_is_not_needed_and_a_wrong_one_does_not_matter(self):
        async with open_socket(token='nope') as communicator:
            await communicator.send_to(text_data=PING)

            self.assertEqual(await communicator.receive_json_from(), PONG)

    async def test_anything_that_is_not_a_ping_is_ignored(self):
        async with open_socket() as communicator:
            for text in (
                'not json at all',
                '{"action": "something else"}',
                '[1, 2]',
                '"ping"',
                '{}',
            ):
                await communicator.send_to(text_data=text)
            await communicator.send_to(bytes_data=b'\x00\x01')

            self.assertTrue(await communicator.receive_nothing())
            # And it still answers.
            await communicator.send_to(text_data=PING)
            self.assertEqual(await communicator.receive_json_from(), PONG)

    async def test_a_message_that_is_too_long_is_not_read(self):
        padding = 'x' * (live.MAX_MESSAGE_LENGTH + 1)
        async with open_socket() as communicator:
            await communicator.send_to(text_data=json.dumps({'action': 'ping', 'padding': padding}))

            self.assertTrue(await communicator.receive_nothing())

    async def test_a_connection_that_says_nothing_is_closed(self):
        # A phone that vanished must not keep a connection open for ever.
        with mock.patch.object(live, 'IDLE_SECONDS', 0.05), mock.patch.object(live, 'IDLE_CHECK_SECONDS', 0.02):
            async with open_socket() as communicator:
                await asyncio.sleep(0.3)

                output = await communicator.receive_output(timeout=1)

        self.assertEqual(output['type'], 'websocket.close')
        self.assertEqual(output['code'], 1001)

    async def test_a_connection_that_pings_stays_open(self):
        with mock.patch.object(live, 'IDLE_SECONDS', 0.2), mock.patch.object(live, 'IDLE_CHECK_SECONDS', 0.02):
            async with open_socket() as communicator:
                for _ in range(8):
                    await asyncio.sleep(0.05)
                    await communicator.send_to(text_data=PING)
                    self.assertEqual(await communicator.receive_json_from(), PONG)

    async def test_the_other_sockets_still_need_a_login(self):
        # The heartbeat is the only one that is open: a room is still refused without a token.
        _, connected, code = await connect('/ws/events/00000000-0000-0000-0000-000000000000/')

        self.assertFalse(connected)
        self.assertEqual(code, 4401)
