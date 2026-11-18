import asyncio
import json
import time

from channels.generic.websocket import AsyncWebsocketConsumer

MAX_MESSAGE_LENGTH = 1024

IDLE_SECONDS = 60

IDLE_CHECK_SECONDS = 15


class LiveConsumer(AsyncWebsocketConsumer):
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
                    await self.close(code=1001)
                    return
        except asyncio.CancelledError:
            pass
