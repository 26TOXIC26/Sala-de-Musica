<p align="center">
  <img src="docs/media/hero.webp" width="100%" alt="Sala de Musica on three phones: a live room, a queue where votes move a song to the top, and a shared playlist">
</p>

<h1 align="center">Sala de Musica</h1>

<p align="center">
  <b>Listen to music together, in real time.</b><br>
  A Flutter app and a Django backend for rooms that vote, playlists that several people edit at once,<br>
  and phones that play the same second of the same song.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.47-64ABB6?logo=flutter&logoColor=white&labelColor=16191D" alt="Flutter 3.47">
  <img src="https://img.shields.io/badge/Django-5.1-64ABB6?logo=django&logoColor=white&labelColor=16191D" alt="Django 5.1">
  <img src="https://img.shields.io/badge/PostgreSQL-16-64ABB6?logo=postgresql&logoColor=white&labelColor=16191D" alt="PostgreSQL 16">
  <img src="https://img.shields.io/badge/Redis-7-64ABB6?logo=redis&logoColor=white&labelColor=16191D" alt="Redis 7">
  <img src="https://img.shields.io/badge/Android%20%7C%20iOS%20%7C%20web-A5D2A2?labelColor=16191D" alt="Android, iOS and web">
</p>

<p align="center">
  <a href="#what-it-does">What it does</a> ·
  <a href="#screens">Screens</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="#what-is-withheld">What is withheld</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#the-api">API</a> ·
  <a href="#security">Security</a> ·
  <a href="#tests-and-ci">Tests</a>
</p>

---

Sala de Musica is our version of *Music Room*, a project of the 42 school. The subject asks for three
services: **Music Track Vote**, **Music Playlist Editor** and **Music Control Delegation**. All three are here,
with accounts, friends, privacy levels, an offline mode, and Free and Premium plans around them. One code base runs
on Android, on iOS and in the browser.

> [!IMPORTANT]
> **This repository does not run, on purpose.** Because of the rules of 42 / 1337, the code of 23 core files is removed,
> and each of them holds only a notice. Everything else is here: the other code, the tests, and this page, which
> describes the complete project. See [what is withheld](#what-is-withheld).

Every animation on this page is made from recordings of the real app talking to the real backend.

## What it does

### The room votes for the next song

<img src="docs/media/vote.webp" width="100%" alt="Three phones vote for the same song, and it climbs from fifth to first place on all of them">

Open a room, let people suggest songs, and the most voted one plays next. Every vote moves the queue on every phone in
the room. A room can be public or invite-only, and it can accept votes only **inside a circle on the map** and
**between two hours**. The server checks both at every single vote.

### Everybody hears the same second

<img src="docs/media/sync.webp" width="100%" alt="Five phones show the same song at the same position while a clock counts the seconds">

The backend keeps the clock of the room, not the phones. Each phone works out how far its own clock is from the
server's, and jumps back into place when it drifts by more than 700 ms. Nobody can pause or skip a live room, and when
every song has played, the list starts again until the room closes.

### Several people edit one playlist

<img src="docs/media/edit.webp" width="100%" alt="Two phones side by side: a song dragged on one of them moves on the other">

Owners, editors and viewers share a playlist and see each move as it happens. Two people can drag songs at the same
moment: the order carries a version number, so a late move never silently overwrites a newer one. The playlist can play
while it is being edited, and the songs that come next follow the changes.

### Hand over the controls

<img src="docs/media/control.webp" width="100%" alt="A friend pauses and plays the music of another phone, and the record stops and starts">

Each phone or browser where you are logged in is a device. Give a friend the control of one of them (play and pause,
the choice of the song, or both) and they drive its music live from **Profile → Manage Delegated Control**. Take it back
whenever you want. The server checks the permission at every command.

### Lose the network, keep the music

<img src="docs/media/offline.webp" width="100%" alt="The signal goes, a song is removed while offline, and the change is sent when the signal is back">

The app keeps a copy of your playlists and events. What you change in a playlist while you are offline is shown at once,
stays on the phone, and is sent in order when the connection returns. If somebody reordered the same playlist
meanwhile, their order wins and the app tells you.

### One app for every screen

<img src="docs/media/screens.webp" width="100%" alt="The app grows from a phone to a tablet to a desktop window, and its layout follows">

From a 320-pixel phone to a wide monitor: tabs at the bottom, then a rail, then a side bar, with cards in columns and two
panes side by side where there is room.

### And around it

| Part | What is there |
|---|---|
| **Accounts** | Email or Google, a verified email before the first login, password reset, a Google account linked to an email account |
| **Profiles** | Three levels of privacy (everyone, friends only, only me), music tastes, a photo |
| **Friends** | Search, requests, accept or decline; only friends can be invited to a room, a playlist or a device |
| **Music** | Search on Deezer, 30-second previews, a player that stays with you on every page |
| **Free and Premium** | Premium adds the choice of who can edit a playlist. No payment: it is a demo of two offers |
| **Look** | A dark and a light theme |
| **Trace** | Every action is logged with the platform, the device and the version of the app |

## Screens

<table>
  <tr>
    <td width="25%"><img src="docs/media/screens/home.webp" alt="Home page"></td>
    <td width="25%"><img src="docs/media/screens/queue.webp" alt="Queue of a live room"></td>
    <td width="25%"><img src="docs/media/screens/search.webp" alt="Search of a song to add"></td>
    <td width="25%"><img src="docs/media/screens/player.webp" alt="Player"></td>
  </tr>
  <tr>
    <td align="center"><b>Home</b></td>
    <td align="center"><b>Live queue</b></td>
    <td align="center"><b>Add a track</b></td>
    <td align="center"><b>Player</b></td>
  </tr>
  <tr>
    <td><img src="docs/media/screens/nearby.webp" alt="Rooms near the user"></td>
    <td><img src="docs/media/screens/review.webp" alt="Review of a new room"></td>
    <td><img src="docs/media/screens/members.webp" alt="Members of a playlist and their roles"></td>
    <td><img src="docs/media/screens/friends.webp" alt="List of friends"></td>
  </tr>
  <tr>
    <td align="center"><b>Rooms near you</b></td>
    <td align="center"><b>Create a room</b></td>
    <td align="center"><b>Roles</b></td>
    <td align="center"><b>Friends</b></td>
  </tr>
  <tr>
    <td><img src="docs/media/screens/profile.webp" alt="Profile with its privacy levels"></td>
    <td><img src="docs/media/screens/edit.webp" alt="Edit profile"></td>
    <td><img src="docs/media/screens/premium.webp" alt="Settings with the Premium plan"></td>
    <td><img src="docs/media/screens/light.webp" alt="Home page with the light theme"></td>
  </tr>
  <tr>
    <td align="center"><b>Privacy levels</b></td>
    <td align="center"><b>Edit profile</b></td>
    <td align="center"><b>Settings</b></td>
    <td align="center"><b>Light theme</b></td>
  </tr>
</table>

<table>
  <tr>
    <td width="50%"><img src="docs/media/screens/desk-room.webp" alt="A live room in a desktop browser"></td>
    <td width="50%"><img src="docs/media/screens/desk-editor.webp" alt="The playlist editor in a desktop browser"></td>
  </tr>
  <tr>
    <td align="center"><b>A live room in the browser</b></td>
    <td align="center"><b>The playlist editor in the browser</b></td>
  </tr>
</table>

## How it works

<img src="docs/media/architecture.svg" width="100%" alt="The Flutter app sends REST calls to the Django backend and receives WebSocket messages; the backend uses PostgreSQL, Redis, Deezer and Mailhog">

| Part | Technology | Folder |
|---|---|---|
| App (Android, iOS, web) | Flutter 3.47, Riverpod, go_router, Dio, just_audio | [`mobile/`](mobile) |
| Backend | Django 5.1, Django REST Framework, Channels (WebSockets), Daphne, JWT | [`backend/`](backend) |
| Data | PostgreSQL 16, Redis 7 | Docker |
| Emails (development) | Mailhog | Docker |

Changes go in through **REST** and come out through **WebSockets**. A phone never tells the others what happened: it asks
the server, and the server tells everybody, so all the phones agree.

### A vote

Two people who vote at the same moment must both count. The vote locks the row of the song (`select_for_update`), and
the database allows one vote per person and song. The same vote sent again takes it back.

```mermaid
sequenceDiagram
    participant A as Phone
    participant S as Django
    participant P as PostgreSQL
    participant R as Redis
    participant B as All phones
    A->>S: POST vote
    Note over S: Invitation, place, time
    S->>P: Lock the song, save, add
    P-->>S: Commit
    S->>R: New queue
    S-->>A: New score
    R-->>B: QUEUE_UPDATED
```

### Two moves in the same playlist

Each move sends the version of the order that the phone was looking at. If the order changed meanwhile, the server refuses
with a **409**, and the app loads the new order before it goes on. Positions are fractions, so a move between two songs
writes one track, not the whole list.

```mermaid
sequenceDiagram
    participant A as Maya
    participant S as Django
    participant B as Adam
    Note over A,B: Both phones show version 7
    A->>S: Move a song, expected version 7
    B->>S: Move another song, expected version 7
    S-->>A: 200, version 8
    S-->>B: PLAYLIST_SYNCED, version 8
    S-->>B: 409, the version is now 8
    B->>S: Move again, expected version 8
    S-->>A: PLAYLIST_SYNCED, version 9
```

### The same second

1. The backend stores when the current song started, and sends that moment with its own time in every playback message.
2. The phone keeps the last 8 differences between the server's time and its own, and trusts the message that travelled
   fastest.
3. From there it knows the exact position of the song. It checks it all the time, and seeks when it is off by more than
   700 ms, at most once every 4 seconds.

<details>
<summary><b>The data model</b></summary>

<br>

```mermaid
erDiagram
    USER ||--o{ FRIENDSHIP : "sends, receives"
    USER ||--o{ EVENT_ROOM : creates
    USER ||--o{ PLAYLIST : creates
    USER ||--o{ DEVICE : owns
    USER ||--o{ TRACK_VOTE : casts
    USER ||--o{ AUDIT_LOG : leaves
    EVENT_ROOM ||--o{ EVENT_INVITE : has
    EVENT_ROOM ||--o{ EVENT_TRACK : queues
    EVENT_TRACK ||--o{ TRACK_VOTE : receives
    PLAYLIST ||--o{ PLAYLIST_MEMBER : has
    PLAYLIST ||--o{ PLAYLIST_TRACK : orders
    DEVICE ||--o{ DEVICE_DELEGATION : "is shared by"
    USER ||--o{ DEVICE_DELEGATION : "is given"

    EVENT_ROOM {
        bool is_public
        bool requires_invite_license
        bool requires_geo_time_license
        datetime playback_started_at
        int playback_cycle
    }
    EVENT_TRACK {
        string track_id
        int score
    }
    PLAYLIST {
        bool is_public
        bool requires_license
        int version
    }
    PLAYLIST_TRACK {
        string track_id
        float position
    }
    PLAYLIST_MEMBER {
        string role
    }
    DEVICE_DELEGATION {
        string scope
    }
```

</details>

<details>
<summary><b>The technical choices, and why</b></summary>

<br>

- **Flutter**: one code base for Android, iOS and the web. **Riverpod** keeps the shared state in providers that the
  pages watch. With **go_router** every page has an address, and one guard decides who may open what. **Dio** is the one
  HTTP client: its interceptors add the login and the log headers, renew an old token once, and turn every failure into
  one sentence.
- **Django and Django REST Framework**: a proven framework with an ORM, migrations, an admin and permissions. **REST and
  JSON** are simple, understood by every client, and documented by Swagger (drf-spectacular).
- **Channels** (WebSockets) only for the live parts: the queue and the clock of a room, the playlist that is being
  edited, the devices, and the heartbeat of the offline mode.
- **PostgreSQL** for the data that belongs together (transactions, row locks). **Redis** passes the live messages between
  the backend processes and counts the tries of the rate limits.
- **Concurrency**: a vote locks the row of the song; a move in a playlist checks the version; the clock of a room locks
  the row of the room.
- **Licenses**: a room can be invite-only, and/or open only inside a place (a circle on the map, the haversine distance)
  and a time window. A playlist can let only its invited editors edit. A device is controlled only by the friends who got
  its license, within its scope.

</details>

## What is withheld

*Music Room* is a project that students of 42 and 1337 still work on, and the rules of the school do not allow the full
solution to be public. The code of these 23 files, about 3,900 lines, is therefore not in this repository, nor in its
history. The files are still at their place, with a notice inside.

| Part | Removed files | What they did |
|---|---|---|
| **Start of the backend** | `backend/core/`: `settings.py`, `asgi.py`, `routing.py` | The settings of Django, the entry point of the server, the addresses of the WebSockets |
| **Accounts** | `backend/apps/authentication/`: `models.py`, `services.py` | The user and the tokens of the emails, the check of a Google login |
| **Vote and room clock** | `backend/apps/events/`: `services.py`, `playback.py`, `consumers.py` | Who may vote, the vote itself, the clock of the room, its WebSocket |
| **Playlist editor** | `backend/apps/playlists/`: `services.py`, `consumers.py` | The roles, the move of a song with its version, the WebSocket |
| **Control of a device** | `backend/apps/devices/`: `services.py`, `consumers.py` | The permissions, the commands and the state of a device |
| **Start of the app** | `mobile/lib/`: `main.dart`, `app/router/app_router.dart`, `core/api/api_client.dart` | The start, the addresses of the pages, the HTTP client |
| **Live connection** | `mobile/lib/`: `core/realtime/socket_link.dart`, `core/offline/live_connection.dart`, `data/live_room_link.dart`, `data/live_room_sync.dart` | The WebSockets of the app, how they come back after a cut, the heartbeat |
| **Music and playlists** | `mobile/lib/data/`: `player_controller.dart`, `room_playback.dart`, `playlist_detail_controller.dart`, `offline_sync.dart` | The player, the position in a live room, the shared editor, the changes made offline |

## Quick start

> [!NOTE]
> These are the steps of the **complete** project. In this repository the backend and the app do not start, because
> [their core files are withheld](#what-is-withheld).

You need **Docker** with Docker Compose, **make**, **git** and **python3** (only to make the keys). For the app, add
**Flutter 3.47** (stable; the CI uses 3.47.7) and **Chrome**, or an Android emulator. The Makefile looks for Flutter in
your `PATH`, then in `~/develop/flutter/bin`. With Flutter 3.50, `make mobile-analyze` reports every import of
`material.dart` as deprecated: use 3.47 for a clean result.

```sh
make env              # writes .env, with a new random SECRET_KEY and random passwords
make backend-up       # builds and starts the backend, Postgres, Redis and Mailhog (a few minutes the first time)
make backend-seed     # demo accounts, a live room and a playlist
make mobile-deps      # the Dart packages (the first time)
make mobile-run       # the app in Chrome, at http://localhost:5001
```

| What | Where |
|---|---|
| The app in the browser | http://localhost:5001 |
| The API: every address documented, to try in the browser (Swagger), with the WebSockets at the top | http://localhost:8000/api/docs/ |
| The emails that the backend sends (Mailhog) | http://localhost:8025 |
| The admin of Django: every table, every log row | http://localhost:8000/admin/ |

**Demo accounts:** `alice@42.fr` and `bob@42.fr`, and the admin `admin@musicroom.local`. Their passwords are random and
live only in your `.env`: `SEED_USER_PASSWORD` for Alice and Bob, `SEED_ADMIN_PASSWORD` for the admin. Read them with
`grep '^SEED_' .env`. `make backend-seed` adds them to an older `.env` that does not have them. They
are for the demo only, never for a real server.

**A new account:** the app says *Check your inbox* and waits. Open the email in Mailhog and follow its link: the page says
*Email verified*, and the app signs in by itself.

### Every way to run it

| Command | What it does |
|---|---|
| `make up` (or `make`) | The backend, then the app in an Android emulator, in one command |
| `make web` | The backend and the app for any browser tab, at http://localhost:5001 |
| `make ios` | The backend and the app in the iPhone Simulator (a Mac with Xcode) |
| `make mobile-run-phone` | Only the app, in the Android emulator (it starts the emulator first) |
| `make mobile-xcode` | Opens the project in Xcode, to use its own Run button |
| `make down` | Closes the phone and stops the backend. The data stays |
| `make clean` | The same, and deletes the data |
| `make fclean` | Deletes everything of this project: containers, volumes, network, images, build files |
| `make re` | `fclean`, then everything again |

The rules that start with `backend-` touch only the backend, and the rules that start with `mobile-` touch only the app.

<details>
<summary><b>A real phone, the Android emulator, and the server address</b></summary>

<br>

The app finds the backend by itself: `http://localhost:8000` in Chrome, `http://10.0.2.2:8000` in the Android emulator.

On a real phone, open **Settings → Server** (from the gear of the Profile tab, or *Open Settings* at the bottom of the
Welcome page of a debug build), write the address of your computer on the same Wi-Fi (for example
`http://192.168.1.20:8000`), then *Test connection* and *Save*.

`make up` opens the virtual phone `musicroom_pixel`, or else the first virtual Android phone of the computer. The emulator
crashes now and then by itself, more often when the computer is short of memory. `make up` then starts it again and runs
the app again: 3 tries, and `PHONE_TRIES=5` changes it.

Only the backend (port 8000) is open to the network, because a real phone needs it. Postgres (5433), Redis (6379) and
Mailhog (1025, 8025) answer only on this computer.

</details>

<details>
<summary><b>Google sign-in</b></summary>

<br>

Write `GOOGLE_CLIENT_ID=...` in `.env`: an OAuth *web* client of Google Cloud. Without it the app shows the Google button
with a development token, which the backend accepts only when `DEBUG=True`.

The profile picture of somebody who signs in with Google is the picture of the Google account, unless the user uploaded a
photo. An account made with an email links its Google account in **Settings → Linked accounts → Link**; the card then says
*Linked*, with the email of the Google account.

A phone needs its own client in Google Cloud (Android: the package `com.musicroom.app` and the SHA-1 of the computer that
builds the app).

</details>

<details>
<summary><b>Every setting of <code>.env</code></b></summary>

<br>

`make env` makes the file from [`.env.example`](.env.example). Git ignores it, and no key or password lives anywhere else.

| Setting | What it is | Default |
|---|---|---|
| `SECRET_KEY` | Signs the login tokens. At least 32 characters. **Needed** | random, by `make env` |
| `DB_PASSWORD` | The password of Postgres. **Needed** | random, by `make env` |
| `DEBUG` | `True` on your computer only. With `False` the backend wants a long `SECRET_KEY`, closes CORS and refuses the development login tokens | `False` (`True` in `.env.example`) |
| `ALLOWED_HOSTS` | The host names that may call the backend, with commas | `*` in `.env.example` |
| `DB_NAME`, `DB_USER`, `DB_HOST`, `DB_PORT` | The database | the ones of `docker-compose.yml` |
| `REDIS_HOST`, `REDIS_PORT` | Redis | `redis`, `6379` |
| `SEED_USER_PASSWORD`, `SEED_ADMIN_PASSWORD` | The passwords of the demo accounts | random, by `make env` |
| `JWT_ACCESS_MINUTES`, `JWT_REFRESH_DAYS` | How long the login tokens live | `60`, `7` |
| `APP_URL` | The address used in the links of the emails | `http://localhost:8000` |
| `EMAIL_HOST`, `EMAIL_PORT`, `EMAIL_USE_TLS`, `DEFAULT_FROM_EMAIL` | The mail server | Mailhog |
| `GOOGLE_CLIENT_ID` | The OAuth web client of Google (several with commas) | none |
| `CORS_ALLOWED_ORIGINS` | The web pages that may call the API when `DEBUG=False`, with commas | none |
| `USE_SQLITE` | `True` runs the backend without Postgres, for tests outside Docker | `False` |

Postgres keeps the password of its first start. To change it later, change it in Postgres too, or delete the data with
`make backend-clean`.

</details>

## The API

Swagger at `/api/docs/` documents every address, and ReDoc is at `/api/redoc/`. In short:

| Address | What is there |
|---|---|
| `/api/auth/` | Register, verify the email, log in, refresh, log out, reset and change the password, Google |
| `/api/users/` | My profile, my photo, my plan, the search of people, the friendships |
| `/api/music/` | The search of songs and their previews |
| `/api/events/` | Rooms, invitations, the queue, suggestions, votes, the playback |
| `/api/playlists/` | Playlists, members and roles, tracks, the order |
| `/api/devices/` | My devices, the delegations, the commands |
| `/api/logs/` | My own rows of the action log |
| `/api/health/` | Is the server up |

| WebSocket | What it sends |
|---|---|
| `/ws/events/{id}/` | `QUEUE_UPDATED` after each vote or suggestion, `PLAYBACK` with the clock of the room |
| `/ws/playlists/{id}/` | `PLAYLIST_SYNCED` with the new order and its version |
| `/ws/devices/{id}/` | `COMMAND`, `STATE`, `REVOKED`, `REMOVED` |
| `/ws/live/` | The heartbeat of the offline mode |

**Every action is logged.** Every request of the app carries the platform, the device and the version of the app in three
headers (`X-Client-Platform`, `X-Device-Model`, `X-App-Version`), and the backend writes one row per request (`/admin/` →
*Audit logs*; `GET /api/logs/` gives a user their own rows). The actions that make no call of their own (the player: play,
pause, next, previous, a move in the song; the look; the address of the server; the opening of the app) are sent to
`POST /api/logs/` and have their name in the column *action*.

## Security

- **JWT**: an access token of 60 minutes, and a refresh token that changes at each use and is refused after.
- **Argon2** passwords, and an email that is checked before the first login.
- **Rate limits** against brute force, counted in Redis.
- **Privacy on the server**: a field is never sent to somebody who may not see it, and a private room or playlist answers
  404 to the others.
- **Only the backend** is open to the network, and only the creator of something changes or deletes it.

<details>
<summary><b>The hazards, what protects from them, and what a real server adds</b></summary>

<br>

| Hazard | What protects from it | What a real server adds |
|---|---|---|
| **Brute force** of the login and the forms | Limits counted in Redis for each address: 5 log ins and 5 registers a minute, 3 *Forgot password* and 3 *Resend* a minute, 5 changes of the password a minute; `X-Forwarded-For` is not believed for the limits. | A lock of the account or a captcha after many failures; limits at the proxy too. |
| **Session theft** (a stolen token) | Short access tokens; the refresh token changes at each use and the old one is refused; *Log out* blocks it; a new password ends every other login. The phone keeps the tokens in its secure storage (Keychain, Keystore). | HTTPS everywhere, shorter access tokens, the list of the logins of a user with a button to end one. |
| **Listening on the network** (man in the middle) | Nothing on the computer of the demo: the app talks `http://` on the local network. | The backend behind HTTPS (a reverse proxy with TLS, `wss://` for the sockets, HSTS), and a release app that refuses `http://`. |
| **The token in the address of a WebSocket** (`?token=`) | A browser cannot put a header on a WebSocket; the token is a short access token, checked before the socket opens. | The proxy does not log the query strings, or the token goes in the first message. |
| **Reading the data of others** (another id in an address) | Every list and object is filtered on the server by who asks; a private room or playlist is a 404 for the others; only the creator changes or deletes; the friends-only and private parts of a profile are never sent to who may not see them; a friend request cannot be accepted by its sender. | — |
| **SQL injection** | Only the ORM of Django (parameterized queries), no raw SQL. | — |
| **Script injection** (XSS) | The app draws text with Flutter widgets, never HTML; the pages of the backend are Django templates that escape every value; a picture address is an uploaded file of the backend or an `http(s)` address (never `javascript:` or `data:`). | A Content-Security-Policy on the pages of the backend. |
| **A file that attacks** (the profile photo) | Pillow opens it and the backend keeps only a new drawing of it (512 pixels, no EXIF, a random name); 5 MB and 5000 x 5000 pixels at most, 20 an hour; `/media/` serves only these files. | A CDN for the files. |
| **A flood** (denial of service) | Limits on the costly calls (60 commands to a device a minute, 120 logged actions a minute, 20 photos an hour); the live socket reads at most 1 KB and closes a connection that is silent for 60 seconds. | Limits at the proxy, more server processes and a connection pool (measured in `backend/benchmarks/REPORT.md`), a CDN. |
| **Finding who has an account** | *Forgot password* and *Resend* answer the same whether the email exists or not; *Log in* says *Invalid email or password.* in both cases. | A captcha on Register. |
| **Secrets in the code** | Keys and passwords in `.env` only; `make env` makes random ones; the CI makes its own key; `DEBUG` off by default; the dev Google token works only with `DEBUG=True`; a Google token must be made for our client ID, by Google, with a verified email. | A secret manager. |
| **The database or Redis open on the network** | Only the backend (8000) is open; Postgres, Redis and Mailhog answer only on this computer, with a random database password. | A private network between the servers. |
| **False headers in the log** | The platform, the device and the version are what the app says: the log is a trace, not a proof. | The proxy writes the real IP; a check of the app by the store (Play Integrity, App Attest). |
| **Old libraries with known holes** | Exact versions (`requirements.txt`, `pubspec.lock`). | Dependabot and `pip-audit` in the CI. |
| **CSRF** | The API reads the login from the header `Authorization`, never from a cookie; the admin of Django has its own CSRF check. | — |

</details>

## Tests and CI

All the tests pass on the complete project. They are all in this repository to read, but none of them can run without
the [withheld files](#what-is-withheld).

```sh
make backend-test     # 600 tests, in Docker (the backend must run: make backend-up)
make mobile-test      # about 6,200 tests of the app
make mobile-analyze   # flutter analyze
```

In the complete project, every push to `main` and every pull request runs the backend tests with Postgres and Redis,
`dart format`, `flutter analyze` and `flutter test` ([`ci.yml`](.github/workflows/ci.yml)). Here the workflow only starts
by hand, because it cannot pass without the withheld files.

The backend in Docker **does not reload by itself**: after you change or pull backend code, run `make backend-up` (or
`docker restart musicroom_backend`, which also applies the new migrations).

**Load test.** `backend/benchmarks/run_load_test.sh` runs k6 against the backend. On one laptop, with one Daphne process,
10 very busy users (about 4 requests every 1.5 seconds each) stay under the goal: 95 % of the answers in less than 400 ms.
In an experiment with 8 server processes, which is not the setup of this repository, the same laptop held 50. These numbers
cover the vote and the playlist editor; the control delegation is in the script but not measured yet. The machine, the
method, the limits and an estimate for real people are in [the report](backend/benchmarks/REPORT.md).

## Free, Premium and offline

**Free and Premium.** Every account is **Free** or **Premium** and switches in **Settings → Subscription**. Premium adds
**choosing who can edit** a playlist: the switch *Only invited people can edit* and the role *Editor*. The backend checks
it (a 403 with the code `premium_required`), and the app then offers **Switch to Premium**. A new account is Free; the demo
accounts are Premium. A Premium account has the badge **Premium account** and a colored ring around its picture.

**Offline.** The Library and the Events tab open from the copy on the phone, and a song that you add, remove or move in a
playlist is shown at once (*Waiting to sync*). A red strip says *You're offline* as long as the server cannot be reached
(a WebSocket with a ping every 4 seconds), and a green one *Back online* when it comes back. Voting and rooms need the
server. To try it: open a playlist, `make backend-down`, add a song, then `make backend-up`.

## Known limits

- A room plays the 30-second previews of Deezer, the only sound that the app may play, one after the other. The phones are
  in sync within a fraction of a second.
- The Google sign-in and the link of Google work in a browser. A phone needs its own client in Google Cloud.
- The load test measures the REST calls, not the WebSockets.
- The iBeacon bonus of the subject is not built.

## The folders

```
backend/             Django
  apps/              authentication, users, events, playlists, music, audit_logs, devices
  core/              settings, middleware, permissions, the live socket
  benchmarks/        the load test and its report
mobile/              Flutter
  lib/app            theme and router
  lib/core           API, sockets, audio, offline, location
  lib/data           models, repositories, providers
  lib/features       one folder per page
  lib/shared         widgets
  test/              the tests, in the same folders
docs/                the pictures of this page, and how AI was used
docker-compose.yml   the backend, Postgres, Redis and Mailhog
Makefile             every command above
```

The icon of the app, its start screens and the icons of the web page come from one picture,
`mobile/assets/icons/logo.png`. On a Mac, `cd mobile && swift tool/make_app_icons.swift` makes every size again.

## The team

Made at 42 by [elmahdidiab](https://github.com/elmahdidiab) and [26TOXIC26](https://github.com/26TOXIC26).

The songs, covers and previews come from the [Deezer API](https://developers.deezer.com) and belong to their owners. The
fonts are [Inter](mobile/assets/fonts/Inter-LICENSE.txt) and
[Plus Jakarta Sans](mobile/assets/fonts/PlusJakartaSans-OFL.txt), under the SIL Open Font License. The subject asks teams
to be open about AI: see [how it was used](docs/AI_USAGE.md).
