"""
The text at the top of the API docs (`/api/docs/` and `/api/redoc/`): how to call the API, and the
**WebSockets**, which the OpenAPI schema cannot describe (it has only HTTP calls). The app relies on both,
so both are documented at the same address.

Plain text only (no Django import): `core/settings.py` reads it before Django is ready.
"""

API_DESCRIPTION = """
The API of **Music Room**: the REST calls below, and the four WebSockets of the live parts (this text).
Every address of the app is here.

## How to call it

- **Format:** JSON in and out (a profile photo is sent as `multipart/form-data`).
- **Login:** `Authorization: Bearer <access>`. The tokens come from `POST /api/auth/login/`,
  `POST /api/auth/social/` (Google) or `POST /api/auth/verification-status/`; `POST /api/auth/refresh/`
  gives new ones (the refresh token changes at each use and the old one is refused). Every call needs the
  login except the ones that give one or that reset a password (`register/`, `login/`, `social/`,
  `refresh/`, `verify-email/`, `verification-status/`, `resend-verification/`, `forgot-password/`,
  `reset-password/` of `/api/auth/`), `GET /api/health/`, `GET /api/music/tracks/{track_id}/preview/` and
  `POST /api/logs/` (an action can happen before the login). A Google account is linked to the account
  that is logged in with the same `POST /api/auth/social/`, sent **with** the login.
- **Logs:** every call is written in the audit log with the headers `X-Client-Platform`, `X-Device-Model`
  and `X-App-Version` (subject V.6). `POST /api/logs/` writes the actions of the app that make no call of
  their own (play, pause, the next song...); `GET /api/logs/` gives a user their own rows.
- **Names:** the words of an address are small letters joined by `-`, and an id has the name of what it
  is (`{event_id}`, `{playlist_id}`, `{user_id}`).
- **Errors:** `{"error": "<a sentence>"}` or the fields that are wrong (`{"<field>": ["<sentence>"]}`),
  with the usual status: 400 wrong data, 401 no login, 403 not allowed (a Premium functionality also gives
  `"code": "premium_required"`), 404 not found or not visible (a private room or playlist is a 404 for the
  people who may not see it), 409 a conflict (the order of a playlist changed meanwhile), 429 too many tries.

## The WebSockets (live updates)

Address: `ws://<server>/ws/...` (`wss://` behind HTTPS). Every message is one JSON object. The rooms, the
playlists and the devices need the login in the address, `?token=<access>`; a socket without a good token
is refused with the close code **4401**, and a room, a playlist or a device that does not exist or that
the user may not see with **4404**. The app sends `{"action": "ping"}` (every few seconds) and the server
answers `{"action": "pong"}`; anything else that a client sends is ignored, unless written below. When a
socket is lost the app reads the state again with REST, then connects again.

### `ws/events/{event_id}/?token=<access>`: a live room (Music Track Vote)

Who: anybody who may see the room (public, created by the user, or invited).

- Server → app, at once and each time the song changes: **`PLAYBACK`**, what plays now on the clock of the
  room, the same fields as `GET /api/events/{event_id}/playback/` (`status`, `server_time`, `track`,
  `started_at`, `position_ms`, `length_ms`, `ends_at`, `next_change_at`, `cycle`...).
- Server → app, after every suggestion and every vote: **`QUEUE_UPDATED`**,
  `{"type": "QUEUE_UPDATED", "queue": [...]}`, the songs of the room in the order of their score (the
  items of `GET /api/events/{event_id}/queue/`).
- App → server: `{"action": "ping"}` → `{"action": "pong", "server_time": <ms>}` (the phone measures the
  difference between its clock and the clock of the server); `{"action": "sync"}` → the `PLAYBACK` of now
  (a phone that comes back from the background).

### `ws/playlists/{playlist_id}/?token=<access>`: a playlist being edited (Music Playlist Editor)

Who: anybody who may see the playlist (public, created by the user, or member).

- Server → app, after every add, removal and move: **`PLAYLIST_SYNCED`**,
  `{"type": "PLAYLIST_SYNCED", "version": 7, "tracks": [...]}`, all the songs in their order (the items of
  `GET /api/playlists/{playlist_id}/tracks/`) and the new version of the order (a move is sent to
  `PUT /api/playlists/{playlist_id}/reorder/` with the version that the phone saw; an older one is a 409).
- App → server: `{"action": "ping"}` → `{"action": "pong"}`.

### `ws/devices/{device_id}/?token=<access>[&player=1]`: a device (Music Control Delegation)

Who: the owner of the device, and the friends who got its control (`POST /api/devices/{device_id}/delegate/`).

- With `player=1` (the owner only): the socket of the device itself, open while the app runs. Server → app:
  **`COMMAND`**, `{"type": "COMMAND", "action": "play" | "pause" | "play_track", "track": {...} | null,
  "by": {...}}`, sent by `POST /api/devices/{device_id}/command/` of a friend (the server checks the
  friendship and the scope of the license first). App → server: `{"action": "state", "now_playing":
  {"track": {...} | null, "playing": true}}`, what the device plays. While this socket is open the device is
  online.
- Without `player=1` (the owner or a friend with a license): server → app **`STATE`**,
  `{"type": "STATE", "online": true, "now_playing": {...}}`, when the socket opens and at every change;
  **`REVOKED`** for a friend whose license was taken back, and **`REMOVED`** when the device is removed:
  then the socket closes (4404).

### `ws/live/`: is the server there? (offline mode)

No login, no data: the app sends `{"action": "ping"}` every 4 seconds and the server answers
`{"action": "pong"}`. A closed socket or a missing pong tells the app at once that the server cannot be
reached (the red strip *You're offline*). A connection that says nothing for 60 seconds is closed.
"""
