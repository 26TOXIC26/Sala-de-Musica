import asyncio
import json
import time

from channels.generic.websocket import AsyncWebsocketConsumer

#: The longest message that the socket reads: a ping is a few bytes, so a bigger one is not read.
MAX_MESSAGE_LENGTH = 1024

#: A connection that says nothing for this long is closed (the app pings every 4 seconds), so a phone
#: that vanished does not keep a connection of the server open for ever.
IDLE_SECONDS = 60

#: How often the idle connections are looked for.
IDLE_CHECK_SECONDS = 15


class LiveConsumer(AsyncWebsocketConsumer):
    """
    The socket that tells the app, **live**, that the server is there (bonus VI.4, the red strip
    *You're offline* and the green one *Back online*): `ws://host:8000/ws/live/`.

    It carries nothing but a heartbeat. The app keeps it open and sends `{"action": "ping"}` every few
    seconds; the server answers `{"action": "pong"}`. When the server stops, when the network goes, or
    when the answer does not come, the app knows at once (a closed socket, or a missing pong) and shows
    the red strip; when the socket opens again it shows the green one. No call of the REST API is
    needed to find out, so the strip is right even when the user does nothing (and the heartbeat is not
    in the log of the requests, which is only for the REST calls).

    **No login is needed**: the strip must work on the pages before the login too, and the socket gives
    nothing away (no data, only the answer to a ping). Anything else that a client writes is ignored,
    and a message that is too long is not read.
    """

    async def connect(self):
        self._heard = time.monotonic()
        await self.accept()
        self._idle_task = asyncio.create_task(self._close_when_idle())

    async def disconnect(self, code):
        task = getattr(self, '_idle_task', None)
        if task is not None:
            task.cancel()

    async def receive(self, text_data=None, bytes_data=None):
        self._heard = time.monotonic()
        if not text_data or len(text_data) > MAX_MESSAGE_LENGTH:
            return
        try:
            data = json.loads(text_data)
        except ValueError:
            return
        if isinstance(data, dict) and data.get('action') == 'ping':
            await self.send(text_data=json.dumps({'action': 'pong'}))

    async def _close_when_idle(self):
        try:
            while True:
                await asyncio.sleep(IDLE_CHECK_SECONDS)
                if time.monotonic() - self._heard > IDLE_SECONDS:
                    # 1001: *going away*.
                    await self.close(code=1001)
                    return
        except asyncio.CancelledError:
            pass
