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
  with owners, editors and viewers.
- **Music Control Delegation:** each copy of the app where you are logged in is a device. You give
  a friend the control of a device (play and pause, the choice of the song, or both) and take it
  back at any time; the friend plays and pauses its music live from the devices page (Profile →
  *Manage Delegated Control*).

Around them: accounts (email or Google), email check and password reset, profiles with three privacy
levels and a photo, friends (every name and picture of a person opens their profile, with *Add friend*),
the search of songs (Deezer), and the 30-second previews.

| Part | Technology | Folder |
|---|---|---|
| App (Android, iOS, web) | Flutter 3.47, Riverpod, go_router, Dio | `mobile/` |
| Backend | Django 5.1, Django REST Framework, Channels (WebSockets), JWT | `backend/` |
| Data | PostgreSQL 16, Redis 7 | Docker |
| Emails (development) | Mailhog | Docker |

The choices, and why: [`DEFENSE.md`](DEFENSE.md). The whole plan, with every step: [`plan.md`](plan.md).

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

**A new account:** the app says *Check your inbox* and waits. Open the email in Mailhog and open its
link in the browser: the page says *Email verified*. The app (which asks the backend every few seconds)
shows the same *Email verified* for two seconds, and then signs in by itself.

**The profile photo:** a user chooses it in *Profile → Edit profile*. The backend keeps the picture (a
square of 512 pixels at most) in the Docker volume `media_data` and sends it at `/media/avatars/…`;
`make clean` deletes it with the data. Every answer that has a person gives the full address of the
picture, built with the host that the app used (`localhost`, `10.0.2.2` or the IP of the computer).

**Who can reach what:** only the backend (port 8000) is open to the network (a real phone on the same
Wi-Fi needs it). The database (5433), Redis (6379) and Mailhog (1025, 8025) answer only on this computer.

**The demo accounts** of `make backend-seed` (only for the demo, never for a real server):
`alice@42.fr` and `bob@42.fr`, and the admin `admin@musicroom.local`. Their passwords are **not in the
code**: they are in your `.env` (`SEED_USER_PASSWORD` for Alice and Bob, `SEED_ADMIN_PASSWORD` for the
admin). `make env` writes random ones, and `make backend-seed` adds them to an older `.env`. Read them
with `grep '^SEED_' .env`. The command stops with a clear sentence if one is missing or too short.

**The app:**

```sh
make mobile-deps        # the Dart packages (the first time)
make mobile-run         # the app in Chrome, at http://localhost:5001
make web                # or: the backend + the app for any browser tab, at http://localhost:5001
make mobile-run-phone   # or: in the Android emulator (it starts the emulator first)
make ios                # or: the backend + the app in the iPhone Simulator (a Mac with Xcode)
make mobile-xcode       # or: open the project in Xcode, to use its own Run button
```

The iPhone rules need Xcode (free, App Store); without it they stop at once and say what to install:
`make check-xcode`. Everything else, the layout for every screen size included, can be tried in a
browser with `make web`.

**Any screen (bonus VI.1, multi-platform):** the same app runs on Android, in a browser and in the
iPhone Simulator (`make ios`), and its layout follows the size of the window, from a 320-pixel
phone to a big computer screen. A phone has the Figma layout with the tabs at the bottom; a tablet or a phone held sideways has the tabs in a rail on the left; a computer has a
side bar with the name of the app. The pages use the room: cards in columns, two panes side by side
(the live room, the playlist editor, Now Playing, the profile), forms in a readable column, and the
sheets become windows in the middle of the screen. To see it, run `make web` and resize the browser
window (or use the phone and tablet sizes of the developer tools). How it is built: `plan.md`, Phase 9.

The app finds the backend by itself: `http://localhost:8000` in Chrome, `http://10.0.2.2:8000` in the
Android emulator. On a real phone, open **Profile → the gear (Settings) → Server** and write the
address of your computer on the same Wi-Fi (for example `http://192.168.1.20:8000`), then *Test
connection* and *Save*.

**Google sign-in (optional):** write `GOOGLE_CLIENT_ID=...` in `.env` (an OAuth *web* client of Google
Cloud). Without it the app shows the Google button with a development token, which the backend accepts
only when `DEBUG=True`. **The profile picture of somebody who signs in with Google is the picture of the Google
account** (the same as in Gmail), read again at every sign in; a photo that the user uploads in the app wins
over it. **An account made with an email links its Google account** in *Settings → Linked accounts → Link*; the card then says
*Linked*, with the email of the Google account. (A phone needs its own client in Google Cloud: until then, Google is tried in Chrome.)

**One command for everything:** `make up` (also plain `make`) starts the backend, opens the virtual
Android phone (`musicroom_pixel`, or else the first virtual Android phone of the computer) and runs the app in it; `make down` closes the phone and stops the backend (the data
stays). `make clean` also deletes the data. `make re` deletes everything and builds it again (slow). They touch only this
project: the other Docker data of the computer is never deleted.
The Android emulator has a bug that kills it now and then, at random (more often when the computer is
short of memory). When it does, `make up` and `make mobile-run-phone` start the phone again, from
zero, and run the app again (3 tries in all; `PHONE_TRIES=5` changes it, see `plan.md` section 2.5).
The rules that start with `backend-` touch only the backend (`backend-up`, `backend-down`,
`backend-seed`, `backend-test`, `backend-logs`...), and the rules that start with `mobile-` touch only
the app (`mobile-run`, `mobile-run-phone`, `mobile-down`, `mobile-test`...).

## The settings (`.env`)

Every key and password is only in `.env`, which git ignores (`.env.example` shows every setting, with
no secret). The backend does not start without `SECRET_KEY` and `DB_PASSWORD`. `DEBUG=True` is for your
computer only; with `DEBUG=False` the backend also wants a long `SECRET_KEY`, closes CORS and refuses the
development login tokens.

## Tests and checks

```sh
make backend-test             # the backend tests (in Docker; the backend must run: make backend-up)
make mobile-test      # the tests of the app
make mobile-analyze   # flutter analyze
```

The backend in Docker **does not reload by itself**: after you change or pull backend code, run
`make backend-up` (or `docker restart musicroom_backend`, which also applies the new migrations). An old
backend answers 404 to the new calls (for example the clock of a room, so a live room plays nothing).

**CI:** every push to `main` and every pull request runs the backend tests (with Postgres and Redis),
`dart format`, `flutter analyze` and `flutter test` on GitHub (`.github/workflows/ci.yml`, the tab
*Actions*).

**Load test** (subject V.7): `backend/benchmarks/run_load_test.sh` (after `make backend-up`). The machine, the
method and the results are in [`backend/benchmarks/REPORT.md`](backend/benchmarks/REPORT.md). The test covers the 3
services; `LOADTEST_SERVICES=vote,editor` runs the first test (two services).

## The folders

```
backend/            Django: apps/ (authentication, users, events, playlists, music, audit_logs,
                    devices), core/ (settings, middleware, permissions), benchmarks/ (the load test)
mobile/             Flutter: lib/app (theme, router), lib/core (API, sockets, audio),
                    lib/data (models, repositories, providers), lib/features (one folder per page),
                    lib/shared (widgets), test/
docker-compose.yml  The backend, Postgres, Redis and Mailhog
Makefile            Every command above
plan.md             The plan, the decisions, the gaps found, and a note for every mini phase
DEFENSE.md          The notes for the defense: the choices, the limits, how AI was used
mini-phases-darija.md   Every mini phase explained in Darija
en.subject.pdf      The subject
```

## The icon and the start screens

The icon of the app (Android, iOS), its start screens and the icons of the web page (the tab icon
too) all come from one picture: `mobile/assets/icons/logo.png`. To change the logo, replace that
file and run, on a Mac (it uses the picture tools of macOS):

```sh
cd mobile && swift tool/make_app_icons.swift
```

It makes every size again (the files are in git, so the other computers do not need to run it).
`mobile/test/app_icons_test.dart` checks the sizes and the files.

## Free and Premium (bonus VI.3)

Every account is on one of two offers, **Free** or **Premium**, and switches in **Settings > Subscription**
(there is no payment: it is a demo of the two offers). Premium adds one thing: **choosing who can edit** a
playlist, that is the switch *Only invited people can edit* and the role *Editor*. A Free user can listen, vote,
make playlists, add and move songs, and share a playlist with a friend as a *viewer*. The backend checks it (a
403 with the code `premium_required`); the app shows the sentence with a link **Switch to Premium**, and makes the
call again when it worked.

A new account is **Free**. The demo accounts of `make backend-seed` are **Premium**, so nothing of the mandatory part
is behind the offer: to see the Free side, log in as one of them, open Settings > Subscription and press *Switch to
Free*. Going back to Free takes nothing away. Details: `plan.md`, *Free and Premium*.

**A Premium account is easy to see.** Its profile has the badge **Premium account** under the name, and its picture
has a **ring of the primary color** of the app: big with a soft halo on the Profile tab, on the Edit Profile page and
on the profile of that person when somebody else opens it, and a thin ring on **every small picture of that person**
in the app (the small picture at the top of every tab, the friends and their requests, the notifications, the members
of a playlist, the host of a room and of an invitation, the people of the devices and the lists to choose friends). The
backend says only `is_premium`, a yes or no, next to every picture (the name of the offer stays private). A Free
account has no ring and no badge.

## Offline mode (bonus VI.4)

The app works without the server. It keeps a copy of the last playlists and events, so the Library and
the Events tab still open, and a song that you add, remove or move in a playlist is kept on the phone and
shown at once (*Waiting to sync*). A small **red strip** says *You're offline* (at the bottom of a phone, at the top of a
wide window; a tablet and a computer have it at the top) and stays as long as the connection is lost; when it is back the
strip turns **green** (*Back online*) and goes away five seconds later. It is **live**: the app keeps a WebSocket
(`ws/live/`, no login needed) open with a ping every 4 seconds, so the strip changes by itself, with nobody touching the
app, as soon as the server stops (red) or comes back (green, in about a second). A failure is only a doubt: the app asks
`GET /api/health/` once before it says that the server is gone, so the strip does not flash. In a browser it also follows the
network of the device: **WiFi off = red**, even if the backend runs on the same computer.
When the server answers again the changes are sent, in order; if somebody changed the order of the same
playlist meanwhile, the other person wins and the editor tells you. Voting and rooms need the server.

To try it: open the app, open a playlist, stop the backend (`make backend-down`), add a song, then start
the backend again (`make backend-up`). Details and the rules of the conflicts: `plan.md`, *Offline mode*.

## Every request is logged

The subject asks that every action of the app is logged on the backend with the platform, the device
and the version of the app. The app sends them in three headers (`X-Client-Platform`,
`X-Device-Model`, `X-App-Version`) and the backend writes one row per request (`/admin/` → *Audit
logs*; `GET /api/logs/` gives a user their own rows). The actions that make no call of their own (the
player: play, pause, next, previous, a move in the song; the look; the address of the server; the opening
of the app) are sent to `POST /api/logs/`, and have their name in the column *action*.
