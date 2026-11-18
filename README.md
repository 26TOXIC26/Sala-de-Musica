# Music Room

[![CI](https://github.com/elmahdidiab/Sala-De-Musica/actions/workflows/ci.yml/badge.svg)](https://github.com/elmahdidiab/Sala-De-Musica/actions/workflows/ci.yml)

A mobile app to listen to music together (the 42 project *Music Room*). The three services of the
subject are built:

- **Music Track Vote:** a live room where everybody suggests songs and votes; the most voted song
  plays next. Rooms can be public or invite-only, and can have a place and a time window.
  **Everybody in a room hears the same song at the same moment:** the backend keeps the clock of the
  room (it starts when the room starts, goes on until its end, and starts the list again when every song
  played), and nobody can pause or skip it.
- **Music Playlist Editor:** a playlist that several friends edit at the same time, in real time,
  with owners, editors and viewers. It can be played while it is modified: the songs that come next
  follow the changes of the others.
- **Music Control Delegation:** each copy of the app where you are logged in is a device. You give
  a friend the control of a device (play and pause, the choice of the song, or both) and take it
  back at any time; the friend plays and pauses its music live from the devices page (Profile →
  *Manage Delegated Control*).

Around them: accounts (email or Google, and a Google account linked to an email account), email check and
password reset, profiles with three privacy levels and a photo, friends, the search of songs (Deezer), and
the 30-second previews.

| Part | Technology | Folder |
|---|---|---|
| App (Android, iOS, web) | Flutter 3.47, Riverpod, go_router, Dio | `mobile/` |
| Backend | Django 5.1, Django REST Framework, Channels (WebSockets), JWT | `backend/` |
| Data | PostgreSQL 16, Redis 7 | Docker |
| Emails (development) | Mailhog | Docker |

## What you need

- **Docker** with Docker Compose, **make**, **git**, **python3** (only to make the keys).
- For the app: **Flutter 3.47** (stable) and **Chrome**, or an Android emulator (Android Studio).
  The Makefile looks for Flutter in your `PATH`, then in `~/develop/flutter/bin`.

## Run it from a fresh clone

```sh
git clone git@github.com:elmahdidiab/Sala-De-Musica.git
cd Sala-De-Musica

make env              # makes .env from .env.example, with a new random SECRET_KEY and DB_PASSWORD
make backend-up       # builds and starts the backend, Postgres, Redis and Mailhog (the first time: a few minutes)
make backend-seed     # the demo accounts, a live room and a playlist
```

Then:

| What | Where |
|---|---|
| The API, every address documented and tried in the browser (Swagger), and the WebSockets (the text at the top) | http://localhost:8000/api/docs/ |
| The addresses of the API (for example `/api/events/`) | under http://localhost:8000/api/ |
| The emails that the backend sends (Mailhog) | http://localhost:8025 |
| The admin of Django (every table, every log row) | http://localhost:8000/admin/ |

**The demo accounts** of `make backend-seed` (only for the demo, never for a real server):
`alice@42.fr` and `bob@42.fr`, and the admin `admin@musicroom.local`. Their passwords are **not in the
code**: they are in your `.env` (`SEED_USER_PASSWORD` for Alice and Bob, `SEED_ADMIN_PASSWORD` for the
admin). `make env` writes random ones, and `make backend-seed` adds them to an older `.env`. Read them
with `grep '^SEED_' .env`.

**A new account:** the app says *Check your inbox* and waits. Open the email in Mailhog and open its
link in the browser: the page says *Email verified*, and the app signs in by itself.

**Who can reach what:** only the backend (port 8000) is open to the network (a real phone on the same
Wi-Fi needs it). The database (5433), Redis (6379) and Mailhog (1025, 8025) answer only on this computer.

## The app

```sh
make mobile-deps        # the Dart packages (the first time)
make mobile-run         # the app in Chrome, at http://localhost:5001
make web                # or: the backend + the app for any browser tab, at http://localhost:5001
make mobile-run-phone   # or: in the Android emulator (it starts the emulator first)
make ios                # or: the backend + the app in the iPhone Simulator (a Mac with Xcode)
make mobile-xcode       # or: open the project in Xcode, to use its own Run button
```

**One command for everything:** `make up` (also plain `make`) starts the backend, opens the virtual
Android phone (`musicroom_pixel`, or else the first virtual Android phone of the computer) and runs the
app in it; `make down` closes the phone and stops the backend (the data stays). `make clean` also deletes
the data, and `make fclean` deletes everything of this project (containers, volumes, network, images and
the build files of the app); `make re` builds it all again. The Android emulator crashes now and then by
itself (more often when the computer is short of memory): `make up` then starts the phone again and runs
the app again (3 tries; `PHONE_TRIES=5` changes it). The rules that start with `backend-` touch only the
backend, and the rules that start with `mobile-` touch only the app.

**The server address:** the app finds the backend by itself (`http://localhost:8000` in Chrome,
`http://10.0.2.2:8000` in the Android emulator). On a real phone, open **Settings → Server** (from the
gear of the Profile tab, or *Open Settings* at the bottom of the Welcome page of a debug build) and write
the address of your computer on the same Wi-Fi (for example `http://192.168.1.20:8000`), then *Test
connection* and *Save*.

**Google sign-in:** write `GOOGLE_CLIENT_ID=...` in `.env` (an OAuth *web* client of Google Cloud).
Without it the app shows the Google button with a development token, which the backend accepts only when
`DEBUG=True`. The profile picture of somebody who signs in with Google is the picture of the Google account,
unless the user uploaded a photo. An account made with an email links its Google account in **Settings →
Linked accounts → Link**; the card then says *Linked*, with the email of the Google account. A phone needs
its own client in Google Cloud (Android: the package `com.musicroom.app` and the SHA-1 of the computer
that builds the app).

## The settings (`.env`)

Every key and password is only in `.env` (`.env.example` shows every setting, with no secret). The backend
does not start without `SECRET_KEY` and `DB_PASSWORD`. `DEBUG=True` is for your computer only; with
`DEBUG=False` the backend also wants a long `SECRET_KEY`, closes CORS and refuses the development login
tokens.

## The technical choices

- **Flutter** (one code base for Android, iOS and the web) with **Riverpod** (the shared state lives in
  providers that the pages watch), **go_router** (every page has an address, and one guard decides who may
  open what) and **Dio** (one HTTP client whose interceptors add the login and the log headers, renew an old
  token once, and turn every failure into one sentence).
- **Django + Django REST Framework**: a proven framework with an ORM, migrations, an admin and the
  permissions of DRF. **REST + JSON** for the API: simple, understood by every client, documented by
  Swagger (drf-spectacular). **Channels** (WebSockets) only for the live parts: the queue and the clock of a
  room, the playlist that is being edited, the devices, and the heartbeat of the offline mode.
- **PostgreSQL** for the data that belongs together (transactions, row locks), **Redis** to pass the live
  messages between the backend processes and to count the tries of the limits.
- **Concurrency:** a vote locks the row of the song (`select_for_update`, one vote per user and song); a move
  in a playlist sends the version of the order that the phone saw, and an older one is a **409** (the app
  loads the list again); positions are fractions, so a move changes one row; the clock of a room locks the
  row of the room.
- **Licenses:** a room can be invite-only, and/or open only inside a place (a circle on the map, the
  haversine distance) and a time window; the server checks them at every vote. A playlist can let only its
  invited editors edit. A device is controlled only by the friends who got its license, with its scope,
  checked at every command.

## Security

The protections: JWT tokens (an access token of 60 minutes, a refresh token that changes at each use and is
refused after), Argon2 passwords, the email checked before the first login, limits against brute force, the
privacy decided on the server (a field is never sent to somebody who may not see it), a private room or
playlist answers 404 to the others, only the creator changes or deletes, and only the backend is open to the
network.

The other hazards, and what protects from them:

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

## Every action is logged

Every request of the app carries the platform, the device and the version of the app in three headers
(`X-Client-Platform`, `X-Device-Model`, `X-App-Version`), and the backend writes one row per request
(`/admin/` → *Audit logs*; `GET /api/logs/` gives a user their own rows). The actions that make no call of
their own (the player: play, pause, next, previous, a move in the song; the look; the address of the
server; the opening of the app) are sent to `POST /api/logs/` and have their name in the column *action*.

## Tests and checks

```sh
make backend-test     # the backend tests (in Docker; the backend must run: make backend-up)
make mobile-test      # the tests of the app
make mobile-analyze   # flutter analyze
```

The backend in Docker **does not reload by itself**: after you change or pull backend code, run
`make backend-up` (or `docker restart musicroom_backend`, which also applies the new migrations).

**CI:** every push to `main` and every pull request runs the backend tests (with Postgres and Redis),
`dart format`, `flutter analyze` and `flutter test` (`.github/workflows/ci.yml`, the tab *Actions*).

**Load test** (subject V.7): `backend/benchmarks/run_load_test.sh` (after `make backend-up`). The machine, the
method and the results are in [`backend/benchmarks/REPORT.md`](backend/benchmarks/REPORT.md).

## Bonuses

**Any screen (VI.1, multi-platform):** the same app runs on Android, in a browser and in the iPhone
Simulator, and its layout follows the size of the window, from a 320-pixel phone to a big computer screen:
the tabs at the bottom on a phone, in a rail on a tablet, in a side bar on a computer; cards in columns and
two panes side by side where there is room. Try it with `make web` and resize the window.

**Free and Premium (VI.3):** every account is **Free** or **Premium** and switches in **Settings >
Subscription** (no payment: it is a demo of the two offers). Premium adds **choosing who can edit** a
playlist (the switch *Only invited people can edit* and the role *Editor*). The backend checks it (a 403
with the code `premium_required`); the app offers **Switch to Premium**. A new account is Free; the demo
accounts are Premium. A Premium account has the badge **Premium account** and a ring of the primary color
around its picture.

**Offline mode (VI.4):** the app keeps a copy of the last playlists and events, so the Library and the
Events tab still open, and a song that you add, remove or move in a playlist is kept on the phone and shown
at once (*Waiting to sync*). A red strip says *You're offline* as long as the server cannot be reached (a
WebSocket with a ping every 4 seconds), and a green one *Back online* when it comes back; then the changes
are sent in order, and if somebody changed the order of the same playlist meanwhile, the other person wins
and the editor says so. Voting and rooms need the server. To try it: open a playlist, `make backend-down`,
add a song, then `make backend-up`.

## Known limits

- A room plays the 30-second previews of Deezer (the only sound that the app may play), one after the
  other; the phones are in sync within a fraction of a second.
- The Google sign-in and the link of Google work in a browser; a phone needs its own client in Google Cloud.
- The load test measures the REST calls, not the WebSockets.
- The iBeacon bonus (VI.2) is not built.

## The folders

```
backend/            Django: apps/ (authentication, users, events, playlists, music, audit_logs,
                    devices), core/ (settings, middleware, permissions), benchmarks/ (the load test)
mobile/             Flutter: lib/app (theme, router), lib/core (API, sockets, audio),
                    lib/data (models, repositories, providers), lib/features (one folder per page),
                    lib/shared (widgets), test/
docker-compose.yml  The backend, Postgres, Redis and Mailhog
Makefile            Every command above
```

The icon of the app, its start screens and the icons of the web page come from one picture,
`mobile/assets/icons/logo.png`; on a Mac, `cd mobile && swift tool/make_app_icons.swift` makes every size
again.

## How AI was used

The subject asks to be open about it. The first version of the backend came with the first commits. From
then on, most of the code (the Flutter app and its tests, the later changes of the backend, the CI, the
load test) and these documents were written with **Claude Code**, an AI coding assistant; the commits made
with it say `Co-Authored-By: Claude`. The team asked for each change, checked it, tried the app, and took
the decisions (for example Google only, the third service, how a live room plays).
