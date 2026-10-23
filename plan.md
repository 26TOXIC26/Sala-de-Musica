# Music Room — Flutter Front-End Plan

Date: 2026-10-16 (updated 2026-10-18: the work is now cut into mini phases, see part 8)
Design: [Figma file](https://www.figma.com/design/5MmL1ZqWdpRW1DGLKcUvcJ/Untitled?node-id=0-1) (11 original phone screens, plus 30 added on 2026-10-17, all 390 px wide)
Rules: `en.subject.pdf` (42 "Music Room")
Backend: `backend/` in this repo (Django)

This plan says **what we build in Flutter, page by page, and how each page talks to the backend**. It also describes the whole infrastructure: what runs, how to start it, and how a phone reaches it.

**Start at part 8.** There the work is cut into small mini phases (one page, or less). We do one at a time and stop after each.

> I wrote this by reading the backend code and looking at the Figma screens. I did not start the backend. Things marked "(code read)" were not run. On 2026-10-18 I checked that the backend runs on this computer and that the alice login works.

Status words used in this file:
- **Ready** = the code exists in the backend today.
- **Partly** = it works, but something the design needs is missing.
- **Missing** = nothing in the backend yet.

## Contents

1. [Big picture](#1-big-picture)
2. [Infrastructure](#2-infrastructure)
3. [Backend cheat sheet](#3-backend-cheat-sheet)
4. [The Flutter app](#4-the-flutter-app)
5. [Pages drawn in Figma (11)](#5-pages-drawn-in-figma)
6. [Extra pages (now drawn in Figma)](#6-extra-pages-now-drawn-in-figma)
7. [Backend problems and decisions](#7-backend-problems-and-decisions)
8. [Mini phases (the build order)](#8-mini-phases-the-build-order)
9. [Subject checklist](#9-subject-checklist)
10. [Be ready to explain](#10-be-ready-to-explain)
11. [Small glossary](#11-small-glossary)

---

## 1. Big picture

Music Room is a mobile app where people share music live. They suggest tracks, vote on the queue, and edit playlists together.

- The **Flutter app** is only a *remote control*. It shows data and sends actions. It does not keep the truth.
- The **backend** is the truth. All data is stored in Postgres.
- **Live parts** (queue votes, playlist changes) use a WebSocket. This is a connection that stays open, so the server can push changes to every phone.

The subject asks for 3 services. We must do at least 2.

| Service | Backend | Figma | Our plan |
|---|---|---|---|
| Music Track Vote (events) | Ready | yes | Phase 4 |
| Music Playlist Editor | Ready, small fixes needed | yes | Phase 5 |
| Music Control Delegation | **Missing** | yes | Phase 7, optional |

```
  PHONE (Flutter app)                       COMPUTER / SERVER (Docker)
 +---------------------+   REST (JSON)    +-----------------------------+
 | Screens             | ---------------> | backend (Django + Daphne)   |----> postgres (all data)
 | State (Riverpod)    | <--------------- |   /api/...      port 8000   |----> redis    (live messages)
 | API client (Dio)    |   WebSocket      |   /ws/...                   |----> mailhog  (test emails)
 | Audio player        | <==============> |                             |
 +---------------------+                  +--------------+--------------+
    |         |                                           |
    |         +-- Google login SDK                        +----> Deezer API (search + 30 s previews)
    |             gives a token -> we send it to backend  +----> Google (token check)
    +-- GPS (only for rooms limited by location)
```

---

## 2. Infrastructure

### 2.1 What runs today (`docker-compose.yml`)

| Service | Image | Port on your computer | Job |
|---|---|---|---|
| `postgres` | postgres:16-alpine | 5433 | Main database (`musicroom_db`). Data kept in volume `postgres_data`. |
| `redis` | redis:7-alpine | 6379 | Carries live messages between backend processes (Django Channels). |
| `mailhog` | mailhog/mailhog | 1025 (SMTP), **8025** (web) | Catches the verification and password-reset emails. Read them at http://localhost:8025. |
| `backend` | built from `backend/Dockerfile` (Python 3.11) | **8000** | Waits for the DB, runs migrations, starts `daphne` (serves REST and WebSocket). |

Useful addresses (replace `localhost` with the server address on a phone):

| What | URL |
|---|---|
| API base | `http://localhost:8000/api/` |
| Swagger (API docs, required by the subject) | `http://localhost:8000/api/docs/` |
| ReDoc / OpenAPI file | `/api/redoc/` and `/api/schema/` |
| Django admin (see data and audit logs) | `/admin/` |
| WebSocket base | `ws://localhost:8000/ws/` |
| Old web test player (dev only) | `/player/` |

### 2.2 First run

1. Create the `.env` file in the repo root (see 2.4). The backend container will not start without it.
2. `make up` (build and start everything).
3. `make seed` (demo users, one event, one playlist).
4. Open `/api/docs/` and `localhost:8025` to check.

Demo accounts created by `make seed` (these are already in the repo, dev only):

| Account | Password |
|---|---|
| `alice@42.fr` | `Password123!` |
| `bob@42.fr` | `Password123!` |
| `admin@musicroom.local` | `AdminPassword123!` |

Alice and Bob are already friends. The seed event "42 School Rooftop Party" has no license switched on, so voting is open. To test location rules, create a new event with the location license on.

### 2.3 Makefile commands

| Command | What it does |
|---|---|
| `make up` / `make down` | Start (and build) / stop |
| `make logs` | Follow backend logs |
| `make migrate` | `makemigrations` + `migrate` |
| `make seed` | Demo data |
| `make createsuperuser` | Admin user |
| `make shell` | Django shell |
| `make test` | Backend tests (auth, users, music, events, playlists, audit logs) |
| `make clean` | Stop and **delete the volumes** (database is lost) |
| `make fclean` / `make re` | Same as `clean` plus `docker system prune -af`. **This deletes all unused Docker images and containers on your whole computer, not only this project.** |
| `make mobile-deps` | Download the Dart packages of the app (`flutter pub get`) |
| `make mobile-run` | Run the app in Chrome at `http://localhost:5000` (`flutter run -d chrome --web-port=5000`). The port is fixed because the browser keeps saved settings for one address and one port. Another port: `make mobile-run WEB_PORT=5001`. Press `q` to stop it. After a new package, stop it and start it again (see 8.2). Another device: `make mobile-run DEVICE=<id>`. If `.env` has a line `GOOGLE_CLIENT_ID=...` (or you write `make mobile-run GOOGLE_CLIENT_ID=...`), the app gets it and the real Google sign-in is on (made in 1.20, see 5.1). |
| `make mobile-emulator` | Start the virtual Android phone `musicroom_pixel` and wait until Android is ready (a window opens; 10 to 40 seconds). **It only starts the phone, it does not open the app.** If the phone is already running it says so (a second phone with the same name cannot start, and Flutter used to hide that error: the command looked dead). The one-time setup and the graphics setting are in 2.5. Close the phone by closing its window |
| `make mobile-run-phone` | Run the app in the phone (it starts the phone first if it is off). The same as `make mobile-run DEVICE=emulator-5554`. **`make mobile-run` alone always opens Chrome**, even when the phone is on, because Chrome is the default device |
| `make mobile-test` | Run the tests of the app |
| `make mobile-analyze` | Look for mistakes and style problems in the code |

Tip: `daphne` does not reload by itself. After you change backend code, run `docker compose restart backend`.

The `mobile-*` commands find Flutter in your PATH, or in `~/develop/flutter/bin`. To use another Flutter: `make mobile-test FLUTTER=/path/to/flutter`. If Flutter is missing, they stop with a clear message.

### 2.4 The `.env` file

The repo has `.env.example` (committed, no real secret). Your own `.env` is a copy of it with a new random `SECRET_KEY`. Git ignores `.env` (a rule in the root `.gitignore`). Both files were made in mini phase 0.1.

To make `.env` on a new computer:

```
cp .env.example .env
```

Then change `SECRET_KEY` in `.env` to a long random text, for example the output of `python3 -c "import secrets; print(secrets.token_urlsafe(50))"`.

The settings have defaults for everything, so a very small file is enough. These lines are active in `.env.example`:

```
SECRET_KEY=...
DEBUG=True
ALLOWED_HOSTS=*
JWT_ACCESS_MINUTES=60
JWT_REFRESH_DAYS=7
APP_URL=http://localhost:8000
```

The subject is strict about this: **passwords and keys must live only in `.env`, and `.env` must be ignored by git.** (See C6 in part 7: the dev database password is still written in `docker-compose.yml`.)

Other settings you can change in `.env` are in the example file, commented out: `EMAIL_*`, `DEFAULT_FROM_EMAIL`, `DB_*`, `REDIS_HOST/PORT`, `USE_SQLITE`, and `GOOGLE_CLIENT_ID` (this one is for the phone app, not for the backend: `make mobile-run` reads it, see 5.1). If you change a `DB_*` value, change it in `docker-compose.yml` too.

### 2.5 How the phone finds the backend

The app must let the user type the server address (subject V.5). Defaults:

| Where the app runs | Server address to use |
|---|---|
| Android emulator | `http://10.0.2.2:8000` |
| iOS simulator | `http://localhost:8000` |
| Real phone, same Wi-Fi | `http://<your computer IP>:8000` (open port 8000 in the firewall) |
| Real Android phone with USB | run `adb reverse tcp:8000 tcp:8000`, then use `http://localhost:8000` |

The WebSocket address is the same host with `ws://` instead of `http://` (and `wss://` for `https://`).

Two things that block plain `http://` in development:
- **Android:** allow clear-text traffic in the *debug* manifest (`android:usesCleartextTraffic="true"`). **Done in 0.10** in `mobile/android/app/src/debug/AndroidManifest.xml`. The `main` manifest (the real app) does not have it, but it has the `INTERNET` permission (the debug and profile builds get that one from Flutter). A test, `mobile/test/android/manifest_test.dart`, checks both rules. **Correction from the 0.11 check:** this flag only controls the Android parts that use Android's own network code (a WebView, a video player, native libraries). The Dart HTTP client of our app (Dio) does **not** look at it: in a real test the release app, which has no flag, still reached `http://10.0.2.2:8000`. So the flag is the right manifest, but it does not make the release app refuse `http://`. If the release app must refuse plain `http://` (open decision D4, see the Phase 0 check report under the Phase 0 table in part 8), the app has to do it itself, in `serverAddressError`.
- **iOS:** add an App Transport Security exception in `Info.plist` for local network.

Use HTTPS and WSS for any real deployment.

**In the app (made in 0.8):** the address is a setting. `mobile/lib/core/config/server_address.dart` has the plain functions: the default address for the device, `cleanServerAddress` and `serverAddressError`. `server_address_provider.dart` has the Riverpod box `serverAddressProvider`: it starts with the saved address or the default one, and `save` and `useDefault` keep it on the device (`shared_preferences`). The page is `/settings` (Profile tab, then the *Settings* button), with only the Server card for now. A good address starts with `http://` or `https://`, has a host name, has an optional port from 1 to 65535, and has no path (a `/` at the end is removed). In Chrome the saved value lives in the browser storage (key `flutter.server_address`) **for one address and one port**. That is why `make mobile-run` always uses `http://localhost:5000`: with a random port, the saved address would look lost after each run. The API client (0.9) will read `serverAddressProvider`.

**The Android emulator on this computer (made in 0.10).** Everything is inside the home folder (no `sudo`, nothing system-wide):

| What | Where | Size |
|---|---|---|
| Android SDK (platform 36, build tools, NDK, emulator, system image Android 14) | `~/Android/Sdk` | about 8 GB |
| Java 21 (Gradle cannot use the Java 25 of Fedora: it has no compiler) | `~/develop/jdk-21` | about 350 MB |
| Gradle downloads (a cache, made again when needed) | `~/.gradle` | about 4 GB |
| The virtual phone `musicroom_pixel` (Pixel 6 size, Android 14, 2 GB RAM, 10 GB disk) and its saved state | `~/.android` | about 5 GB |

Flutter knows the first two (`flutter config --android-sdk ~/Android/Sdk --jdk-dir ~/develop/jdk-21`). `flutter doctor` shows the Android toolchain with a green check and all licenses accepted.

- **Start it:** `make mobile-emulator` (changed on 2026-10-22: it waits until Android is ready and then says what to do next). A phone window opens. To see the app in it: `make mobile-run-phone` (the same as `make mobile-run DEVICE=emulator-5554`; the first Android build takes about 3 minutes, the next ones are fast). **`make mobile-run` alone opens Chrome**: your shell history shows only plain `make mobile-run` commands after the phone started (never `DEVICE=emulator-5554`), so the app never came to the phone, and a second `make mobile-emulator` while the first phone was still open did nothing at all (the real message is *Running multiple emulators with the same AVD is an experimental feature*; Flutter hides it, and the command now says *The phone is already running*). In the emulator the computer is `10.0.2.2`, so the default server address is already right. Close the phone by closing its window (`adb emu kill` also works, in `~/Android/Sdk/platform-tools`).
- **The phone can crash by itself (seen on 2026-10-22).** Twice the process `qemu-system-x86_64` died with signal 11, always in the same place of its graphics code (`libgfxstream_backend`, *create a color buffer*, with the real GPU of the laptop, `hw.gpu.mode=host`), after some minutes of use, once right after the app was removed with `adb uninstall`. Two short tests with the same `adb uninstall` (the app open, and in the background) did not crash it, so the exact trigger is not known. After a crash `make mobile-emulator` starts the phone again; only the saved state of that session is lost. Each crash leaves a dump of about 1 GB in `/var/lib/systemd/coredump` (`coredumpctl list`): the system removes them after some days. If it crashes often for you, tell me: the next thing to try is to switch off Vulkan for the phone (`Vulkan = off` in `~/.android/advancedFeatures.ini`).
- **The graphics setting (important on this laptop).** Two lines of `~/.android/avd/musicroom_pixel.avd/config.ini` were changed: `hw.gpu.enabled=yes` and `hw.gpu.mode=host`. With the default (`auto`) the emulator saw that the Vulkan driver of the NVIDIA card (NVK) is not supported, switched to its own software Vulkan (*lavapipe*) and crashed at once (signal 11), with no message on the screen. With `host` it uses the real OpenGL of the computer and it works. If you make the phone again on another computer and its window closes by itself after one or two seconds, check these two lines first.
- **The no-window mode (`-no-window`) does not work here.** Its software graphics modes crash on this laptop, or the app stops on the splash with `Can't load Kernel binary` in `adb logcat`. Always use the window.
- **To remove it all** (about 17 GB): close the emulator, then `rm -rf ~/Android ~/develop/jdk-21 ~/.gradle ~/.android` (be sure you do not use `~/.gradle` or `~/.android` for another project). The saved state of the phone is about 4.5 GB (`~/.android/avd/musicroom_pixel.avd/snapshots` 2.5 GB and `userdata-qemu.img.qcow2` 2 GB). With the emulator closed, you can delete the `snapshots` folder to get 2.5 GB back (the emulator makes it again later).

### 2.6 What the backend logs (subject V.6)

The app sends 3 headers on every request. The backend saves them in the `AuditLog` table (with user, method, path, status, IP, time):

| Header | Example |
|---|---|
| `X-Client-Platform` | `Android` or `iOS` |
| `X-Device-Model` | `Pixel 8` |
| `X-App-Version` | `1.0.0` |

WebSocket connections are not logged. Every *change* goes through REST, so every action is still logged.

The backend reads the 3 headers in `backend/core/middleware.py` and saves a row for every request whose path starts with `/api/`. A missing header is saved as `Unknown`. **Careful:** the table limits the sizes (platform 50, device 100, version 50 characters). If a header is longer, the database refuses the row and the middleware hides the error (`except Exception: pass`), so the log line is lost without any message. The app therefore cuts the values to those sizes. (A later [BACKEND] step could cut them on the server too.)

**In the app (made in 0.9):** `mobile/lib/core/api/` has three files.
- `client_info.dart`: `ClientInfo` (platform, device, version) and `loadClientInfo()`, called once in `main()`. Platform is `Android`, `iOS` or `Web`. Device is the model (`Pixel 8`), or the browser and the system in Chrome (`Chrome on Linux x86_64`). Version comes from `package_info_plus`. Chrome with `flutter run` has no `version.json`, so there it uses `fallbackAppVersion` (`0.1.0`, a test checks that it is the version of `pubspec.yaml`). Each value is cleaned: plain characters only, never too long.
- `api_client.dart`: `createDio(...)` makes the Dio client for one server address. The base address is `<server>/api/` and the 3 headers are in its base options, so **every** call carries them. `dioProvider` is the client of the app (it talks to the saved address and is made again when the address changes). `dioFactoryProvider` makes a client for any address.
- `connection_check.dart`: `checkConnection(dio)` asks `GET auth/me/` and says *connected* for **any** answer (200, 401, 404, 500...) and *unreachable* when nothing answers (server off, wrong address, no network, too slow: 5 s to reach it).
- The Server card of the Settings page has the *Connection* row of Figma: the **Test connection** button and a pill (*Testing…*, green *Connected*, or *Can't reach the server*). The button tests the address **in the field**, even if it is not saved yet, so you can test first and save after. Typing in the field removes the old result. The card is now 48 pixels taller than in Figma, because the Save row of 0.8 sits under the Connection row.
- Tests use a fake network (`test/helpers/fake_http_adapter.dart`): no test touches the real network.

Checked in a real Chrome with the real backend: *Connected*; after `docker stop musicroom_backend` the pill said *Can't reach the server*; after `docker start musicroom_backend` it said *Connected* again; the newest Audit log row on the server was `Web | Chrome on Linux x86_64 | 0.1.0 | GET /api/auth/me/ 401`.

### 2.7 Testing, load test and CI

- **Backend:** `make test`.
- **Flutter:** unit tests (API client, token refresh, models), widget tests for key pages, one integration test for the happy path. Run `flutter analyze` too.
- **Load test (subject V.7):** the k6 script is `backend/benchmarks/load_test_k6.js`. It ramps to 500 users and checks that 95% of requests are under 400 ms with fewer than 2% errors. Run it with:
  `k6 run -e TARGET_URL=http://localhost:8000 -e TEST_JWT=<access token> -e EVENT_ID=<uuid> -e TRACK_ID=<uuid> backend/benchmarks/load_test_k6.js`
  The report must also say what machine ran the server (CPU, RAM, cloud or local). The script tests REST only, not WebSocket.
- **CI (subject V.8):** there is no CI file yet. Add a GitHub Actions workflow with two jobs: (1) backend tests with Postgres and Redis, (2) `flutter analyze` and `flutter test`.

### 2.8 Later: running it on a server

Use the same `docker-compose.yml` on a small VPS. Put Caddy or Nginx in front for HTTPS and WSS. Set `DEBUG=False`, a real `SECRET_KEY`, a real `ALLOWED_HOSTS`, and close CORS. To handle more users, run more backend containers that share the same Postgres and Redis (the "too many tries" counts of 1.19 are in Redis too, so all the containers share them). **With a proxy in front, change `NUM_PROXIES` from `0` to `1`** in `REST_FRAMEWORK` (`backend/core/settings.py`): with `0` every caller would look like the proxy, and the wrong logins of one person would lock out everybody.

---

## 3. Backend cheat sheet

All paths start with `/api/`. Lists are **not paged** (they return a plain JSON array).

### 3.1 Login rules

- Send `Authorization: Bearer <access token>` on every call, except the public ones: `register`, `verify-email`, `resend-verification`, `login`, `refresh`, `forgot-password`, `reset-password`, and `social` (when logging in).
- Do **not** attach a token to public calls. An old token makes them fail with 401.
- Access token lives 60 min. Refresh token lives 7 days.
- **Too many tries (made in 1.19, gap G6):** for each address, `login` and `register` allow **5 calls a minute**, `forgot-password` and `resend-verification` allow **3**. All the calls count, right or wrong (a good login too). Over the limit the answer is **429** `{detail: "Request was throttled. Expected available in 60 seconds."}` with a `Retry-After` header (the seconds to wait), and the call does nothing (no account, no email). The counts are in Redis (database 1; **if Redis is off, these 4 calls answer 500**, and the other calls still work, tried on 2026-10-22) and the address is the one of the connection (`X-Forwarded-For` is ignored). The app says *Too many tries. Wait a minute.* (see 3.5). The other calls are not limited.
- **Refresh tokens rotate:** `POST auth/refresh/` returns a *new* refresh token and blocks the old one. Always save the new one. Never run two refreshes at the same time.
- What the real backend answers (tried on 2026-10-21): `POST auth/refresh/ {refresh}` gives `200 {access, refresh}` and both tokens are new. The **old** refresh token then gives `401 {detail: "Token is blacklisted", code: "token_not_valid"}`. A garbage token gives `401 {detail: "Token is invalid", ...}`, an empty body gives `400 {refresh: ["This field is required."]}`, and an access token used as a refresh token gives 401. A call with a bad access token gives `401 {detail: "Given token not valid for any token type", code: "token_not_valid", messages: [...]}`, and a call without a token gives `401 {detail: "Authentication credentials were not provided."}`.

### 3.2 Calls

| Area | Call | Body → Result |
|---|---|---|
| Auth | `POST auth/register/` | `{email, password (min 8), display_name}` → 201, sends the verification email |
| | `POST auth/verify-email/` | `{token}` → `{tokens, user}` (logs the user in). `GET ?token=` also works. |
| | `POST auth/resend-verification/` | `{email}` → always 200 |
| | `POST auth/login/` | `{email, password}` → `{tokens:{access,refresh}, user}`. 401 wrong password. **403 with `needs_verification:true`** if email not verified. |
| | `POST auth/refresh/` | `{refresh}` → `{access, refresh}` |
| | `POST auth/logout/` | `{refresh}` (with Bearer) → blocks that refresh token |
| | `POST auth/forgot-password/` | `{email}` → always 200 (`{message: "If that email exists, a password reset link has been sent."}`), sends the email only if the account exists. 400 `{email: ["Enter a valid email address."]}` for a text that is not an email. |
| | `POST auth/reset-password/` | `{token, new_password (min 8)}` → 200 `{message: "Password has been successfully reset."}`. The code is used **once** and expires after 1 hour. 400 `{error: "Invalid reset token."}` (wrong or already used) or `{error: "Password reset token expired."}`; 400 `{token: [...]}` or `{new_password: [...]}` for a field that is empty, missing or too short (spaces at the start and the end are removed from both, so `1234567 ` is only 7). |
| | `POST auth/change-password/` | `{old_password, new_password}` (Bearer) |
| | `POST auth/social/` | `{provider:"google" or "facebook", token}` (the backend knows both; the app only uses `google`, decision D2). Without Bearer = log in or register: 200 `{tokens, user}` (a new email gets a new user, already verified; an email that exists signs in that user). **With Bearer = link the account to me** (200 `{message, user}`, no tokens). 400 `{error: "Failed to verify google token."}` for a token that is not accepted, or `{error: "Social account provided no email."}`. While `DEBUG=True` the token `dev-google-token:<email>` (or `dev-facebook-token:<email>`) is accepted and signs in the user of that email. |
| | `GET auth/me/` | → my short user object |
| Users | `GET` / `PATCH users/me/` | my full profile (see 3.3) |
| | `GET users/search/?q=` | up to 20 users (public fields), not me |
| | `GET users/{id}/` | someone's profile. Friends also get `friends_only_bio`. |
| | `GET users/friendships/` | all my friend rows (all statuses) |
| | `POST users/friendships/` | `{receiver: <user id>}` → new request (PENDING) |
| | `GET users/friendships/received/` and `.../sent/` | incoming pending / my sent |
| | `POST users/friendships/{id}/accept/` and `.../reject/` | only the receiver can do it |
| Music | `GET music/search/?q=&limit=` | list of tracks from Deezer |
| Events | `GET events/` | events I can see: public + mine + invited |
| | `POST events/` | create (I become the host) |
| | `GET events/{id}/` | one event |
| | `GET events/{id}/queue/` | tracks sorted by score, with `my_vote` |
| | `POST events/{id}/tracks/` | suggest a track. 400 if already in the queue. |
| | `POST events/{id}/tracks/{trackRowId}/vote/` | `{value: 1 or -1, latitude?, longitude?}` → `{track_id, new_score, my_vote}`. Same value again = remove my vote. |
| | `POST events/{id}/invite/` | `{user_id}` (host only) |
| | `GET events/invitations/` | events I was invited to |
| Playlists | `GET playlists/` | public + mine + I am a member. Each one includes its `tracks`. |
| | `POST playlists/` | `{title, description?, is_public?, requires_license?}` → I become OWNER |
| | `GET playlists/{id}/` | one playlist with `version` and sorted `tracks` |
| | `POST playlists/{id}/members/` | `{user_id, role: "EDITOR" or "VIEWER"}` (creator only) |
| | `POST playlists/{id}/tracks/` | add a track at the end |
| | `DELETE playlists/{id}/tracks/{trackRowId}/` | remove a track |
| | `PUT playlists/{id}/reorder/` | `{track_id (row id), prev_position?, next_position?, expected_version}` → `{new_version, new_position}`. **409** `{conflict:true}` if someone else changed the order first. |
| Logs | `GET logs/` | last 100 audit rows (see G4) |

### 3.3 Main objects (JSON fields)

| Object | Fields |
|---|---|
| User (login) | `id, email, display_name, avatar_url, is_email_verified, linked_providers` (2.4: a list of names like `["google"]`) |
| My profile | `id, email, display_name, avatar_url, public_bio, friends_only_bio, private_notes, music_preferences (list of text), date_joined` |
| Other profile | `id, display_name, avatar_url, public_bio, music_preferences` (+ `friends_only_bio` for friends) |
| Friendship | `id, sender, sender_name, sender_avatar, receiver, receiver_name, receiver_avatar, status (PENDING, ACCEPTED, REJECTED), created_at` |
| Track (search) | `track_id, title, artist, album, album_art_url, duration_sec, preview_audio_url` |
| Event | `id, title, description, creator, creator_name, is_public, requires_invite_license, requires_geo_time_license, geo_latitude, geo_longitude, geo_radius_meters, time_window_start, time_window_end, tracks_count, created_at` |
| Event track | `id, track_id, title, artist, album_art_url, duration_sec, preview_audio_url, score, added_by (id only), added_at, my_vote (1, -1 or 0)` |
| Playlist | `id, title, description, creator, creator_name, is_public, requires_license, version, tracks_count, tracks, created_at, updated_at` |
| Playlist track | `id, track_id, title, artist, album_art_url, preview_audio_url, duration_sec, position (decimal), added_by (id only), added_at` |

**Two ids per track.** `track_id` is the Deezer id (text). `id` is our own row id (UUID). Voting, removing and reordering use the row `id`. In the reorder body the field is called `track_id`, but it must be the row `id`.

### 3.4 WebSocket (the server only pushes; changes are made with REST)

| Address | Message from server | What to do |
|---|---|---|
| `/ws/events/{eventId}/` | `{"type":"QUEUE_UPDATED","queue":[...]}` after every suggest or vote | Replace the order and scores. **Keep your own `my_vote`** — the pushed items always say `my_vote: 0`. |
| `/ws/playlists/{playlistId}/` | `{"type":"PLAYLIST_SYNCED","version":N,"tracks":[...]}` after add, remove or reorder | Replace the track list and the version. Your own changes come back too. That is fine. |

The events socket answers `{"action":"ping"}` with `{"action":"pong"}`. There is no replay. After a reconnect, load the data again with REST.

### 3.5 Errors

| Code | Meaning | The app should |
|---|---|---|
| 400 | Wrong input. Body is `{field:[messages]}` or `{error:"text"}`. | Show the message at the field |
| 401 | No token or expired (`{detail}`) | Refresh once. If it fails, go to Welcome. (The interceptor does it since 1.13. Since 1.14 the router moves the user to Welcome as soon as the login is gone.) |
| 403 | Not allowed (`{error}`, for example "outside the event perimeter"). At log in, `{error, needs_verification: true}` means the email is not verified yet. | Show the `error` text. For `needs_verification` show the *not verified* banner (kind `emailNotVerified`, made in 1.12). |
| 404 | Not found, or a private item you cannot see | "Not found" page |
| 409 | Playlist order conflict | Reload the playlist and show the conflict card |
| 429 | Too many tries (`{detail}` and the header `Retry-After`) on log in, register, forgot password and resend the email | Show *Too many tries. Wait a minute.* (kind `tooManyRequests`, made in 1.19). The button works again at once: the user decides when to try again. |
| 5xx or no network | Server problem | Retry button. Keep old data on screen. |

**In the app (made in 1.1):** `mobile/lib/core/api/api_exception.dart`. A screen never reads a Dio error or a body by itself. It writes `catch (error) { final problem = ApiException.from(error); ... }`. `problem.kind` (invalid, unauthorized, forbidden, emailNotVerified (1.12), notFound, conflict, tooManyRequests (1.19), server, noNetwork, timeout, unknown) says what to do, `problem.message` is always a sentence for the user, `problem.statusCode` is the code (or `null` when nothing answered), and `problem.fieldErrors` is the first problem of each field for a 400 (for example `{'email': 'Enter a valid email address.'}`; `non_field_errors` is a problem of no field). The shapes were checked on the real backend (not guessed):

| What the backend sends | Example | Result |
|---|---|---|
| `{error}` | 401 `Invalid email or password.`, 403, 400 `Token is required.`, 409 (with extra keys `conflict` and `current_server_version`) | `message` is the `error` text |
| `{detail}` | 401 `Authentication credentials were not provided.`, 403, 404 `No Playlist matches the given query.`, 405, 429 `Request was throttled. Expected available in 60 seconds.`, 400 `JSON parse error` | `message` is the `detail` text, except 401 (`Please log in again.`), 404 (`Not found.`) and 429 (`Too many tries. Wait a minute.`): there the text of Django is too technical |
| `{field: [messages]}` | 400 of Register: `email`, `password`, `display_name` | `fieldErrors`, and `message` is the first one |
| a list of sentences | 400 `["You cannot send a friend request to yourself."]` | `message` is the first one |
| a web page (HTML) | 404 for an unknown address, a 500 crash page | the default sentence of the kind |
| nothing / slow | server off, wrong address, time-out | `noNetwork` / `timeout`, with a default sentence |

A 5xx never shows the text of the server (it says `The server has a problem. Try again in a moment.`). A 429 never shows it either (the number of seconds changes, and the sentence of the app is the same on every page). The 409 body also has `conflict` and `current_server_version`: the conflict screen (Phase 5) reads them from the answer itself. The 409 does not need a new class, only `kind == conflict`.

---

## 4. The Flutter app

### 4.1 Where it lives

A new folder `mobile/` next to `backend/`. Flutter 3.47.7 is installed in `~/develop/flutter`. It is not in the shell PATH, so run `export PATH="$HOME/develop/flutter/bin:$PATH"` first. Chrome works as a test device. The Android SDK and the emulator are installed since mini phase 0.10 (see 2.5). iOS builds need a Mac.

```
mobile/
  pubspec.yaml            pubspec.lock is committed
  env/dev.json            default server address, Google client id (used with --dart-define-from-file)
  assets/                 fonts/, icons/ (SVG from Figma), images/
  lib/
    main.dart
    app/                  router (go_router), theme
    core/                 api client (Dio), interceptors, WebSocket client, config (server address),
                          secure storage, error parser, form rules (name, email, password),
                          helpers (distance, time)
    data/                 models (Dart classes), repositories: auth, users, music, events, playlists
    features/
      auth/  home/  events/  playlists/  player/  profile/  delegation/ (later)
    shared/               AppCard, Pill, PrimaryButton, TrackTile, Avatar, EmptyState, ErrorView, AppHeader
  test/
```

Flow of data: **widget → provider → repository → API client**. The subject also says dependencies must install from a clone with a Makefile. The Makefile targets (`make mobile-deps`, `make mobile-run`, `make mobile-test`, `make mobile-analyze`) were added in mini phase 0.4. The folders above are the goal: we create each one in the mini phase that first needs it.

### 4.2 Packages

| Need | Package |
|---|---|
| Navigation | `go_router` |
| State | `flutter_riverpod` |
| HTTP | `dio` |
| Live connection | `web_socket_channel` |
| Save login tokens | `flutter_secure_storage` |
| Save small settings (server address) | `shared_preferences` |
| Play 30 s previews | `just_audio` |
| GPS | `geolocator` |
| Platform, device, version for the logs | `device_info_plus`, `package_info_plus` |
| Google login | `google_sign_in` (no Facebook package: decision D2) |
| Images and SVG icons | `cached_network_image`, `flutter_svg` |
| Share text | `share_plus` |
| Dates | `intl` |
| JSON models | `json_annotation`, `json_serializable`, `build_runner` |
| Tests | `flutter_test`, `mocktail`, `integration_test` |

Choose these now. Changing the state or routing package later is expensive.

In the project so far (1.9): `go_router`, `flutter_svg`, `flutter_riverpod`, `shared_preferences`, `dio`, `device_info_plus`, `package_info_plus` and `flutter_secure_storage` (11.2); `google_sign_in` (7.2) and `google_sign_in_web` came in 1.20. The others come in the mini phase that first needs them.

**The saved login (made in 1.9).** `mobile/lib/data/auth_session.dart` is the login (the access and the refresh token; its `toString` never writes them). `mobile/lib/data/token_store.dart` has `TokenStore` (read, write, clear) and `SecureTokenStore`, which keeps the two tokens in `flutter_secure_storage`: the Keystore of Android (RSA OAEP + AES-GCM), the Keychain of iOS, and in a browser an encrypted entry of the browser storage (only on `https` or `localhost`). If the storage cannot be read (for example after a restore of the phone), the login counts as *not saved*, the broken data is thrown away and a line is written in the log (never the tokens). `mobile/lib/data/auth_controller.dart` has `AuthController`, an `AsyncNotifier` (a *notifier* holds a value and has methods that change it): the state is `AsyncLoading` while the saved login is read, then `AsyncData(session)` (signed in) or `AsyncData(null)` (signed out). `signIn(session)` saves and says so, `signOut()` clears and says so. A storage that fails never stops the app: the user is simply signed in only for this run, or signed out. The saved login is read in `main()` before the first screen, with a wait of at most 5 seconds (`savedLoginTimeout`). Android: `allowBackup="false"` in the manifest (a copy of the login on Google Drive could not be opened on a new phone, and the storage would fail; a test checks it). Tests use `MemoryTokenStore` (`test/helpers/memory_token_store.dart`), and `pumpApp` gives it by default, so no test touches a real storage.

**The token on every call, and the refresh (made in 1.13).** `mobile/lib/core/api/auth_interceptor.dart` has `AuthInterceptor`, and `dioProvider` (in `api_client.dart`) puts it on the client of the app. An *interceptor* is a helper that sees every call of a Dio client: before it goes out (`onRequest`) and when it fails (`onError`). **On the way out** a call that is not public gets `Authorization: Bearer <access token>` if the user is signed in. The public calls are the 7 of plan 3.1 (`isPublicCall`): register, verify-email, resend-verification, login, refresh, forgot-password, reset-password. `auth/social/` is not in the list: without a login there is no token to send, and with a login it links an account to the user, so it needs the token. **When a call fails with 401** (and it carried a token, it is not public, and it was not repeated yet): (1) the interceptor asks `POST auth/refresh/`, through another Dio client **without** the interceptor, **once** for all the calls that fail together (they wait for the same answer); (2) it saves the new access token **and the new refresh token** (`AuthController.signIn`, so the phone keeps them); (3) it repeats the failed call once with the new token. Only one refresh may run at a time because the backend blocks the old refresh token as soon as it is used: a second refresh with the same token would be refused, and the user would be signed out for nothing. A call that was sent with the old token but fails *after* the refresh ended (its 401 came late) is repeated with the new token without a second refresh. **If the backend refuses the refresh** (400, 401 or 403) the login is dead: the interceptor signs the user out (`AuthController.signOut`) and the call fails with its 401. **If the backend cannot be asked** (no network, a crash, a 429...) the login is kept (the user may only be offline), and the call fails with the network problem, not with "log in again". A refresh that answers 200 without an access token is not a login: nothing is saved. A repeated call that gets 401 again is not repeated again. `SessionAccess` (read, save, clear) is the small door between the interceptor and the login: `dioProvider` gives it the `AuthController`, and a test gives a fake. **Checked:** 33 tests, with a fake backend that rotates the refresh token like the real one (a second refresh with the same token fails the test): 5 calls that fail together make 1 refresh, the new refresh token is saved (in the controller and in the storage), a refused refresh signs out, a network problem does not, and the public calls never carry the token. The shapes of the answers were tried on the real backend (see 3.1). The whole way in the app (an old access token, the refresh, the repeated call) is checked in a real Chrome in 1.14, the first mini phase that makes a call with a token (`GET auth/me/`).

### 4.3 Theme (taken from Figma)

The design is **dark only**. The **Figma color variables are the source of truth** (collection "Music Room — Colors"). On 2026-10-17 the whole file was moved to a cool teal/cyan theme (the old peach and gold colors are gone). Use these values for the Flutter `ColorScheme`:

| Figma variable | Value | Used for |
|---|---|---|
| `background/page` | `#0D0E11` | Page background (also **text on the primary button**, as `text/on-primary`) |
| `surface/card` | `#292A2D` | Cards (radius 12) |
| `surface/text-field` | `#1B1B1F` | Text fields |
| `surface/chip` | `#1F1F23` | Small buttons, chips |
| `surface/raised` | `#343538` | Cover box, progress track |
| `text/primary` | `#E3E2E6` | Main text |
| `text/soft` | `#BBC6CA` | Secondary text |
| `text/muted` | `#8C9DA3` | Hints, disabled |
| `action/primary` (also `accent/cyan`) | `#5FA8B3` | Buttons, links, active tab, progress |
| `status/success` | `#A5D2A2` | Live, public, success (text on it: `text/on-success` `#113816`) |
| `status/warning`, `text/warning` | `#8FC7D1` | Warnings, gold-style badges |
| `text/error` / `surface/error` | `#A9DCE5` / `#17343B` | Error banner text / background |
| `brand/google-red/blue/yellow/green` | `#EA4335`, `#4285F4`, `#FBBC05`, `#34A853` | Google logo only |

Some colors are used with transparency (for example the bottom bar is `background/page` at 95% with a blur, and photo badges are 80–90%). Read the opacity from the node, not from the variable name.

**In the code (made in 0.5):** the colors are in `mobile/lib/app/theme/app_colors.dart`. The Figma name `surface/card` is `AppColors.surfaceCard` (no slash, next word with a capital letter). Figma has 45 variables: 27 are real colors, and 18 are helpers named like `action/primary/opacity-30`. We copy only the 27 and write `withValues(alpha: 0.3)` for the helpers. The dark `ThemeData` is `AppTheme.dark`. The page `/dev` lists the colors (it exists only outside the release app). The test `app_colors_test.dart` compares the code with a snapshot of the Figma variables read on 2026-10-19.

**Heads up on error and warning:** in this teal theme the error banner is dark teal and the warning banner is also cyan, so they look like normal info banners. If you want errors to look different (for example soft red `#FFB4AB` on `#93000A`), add `status/error` in Figma first and then use it in the app.

| Other token | Value |
|---|---|
| Shapes | Card radius 12, small radius 8, chips and badges fully round |
| Sizes | Side padding 20, icon buttons 32 or 44, bottom bar 64 high |
| Fonts | **Plus Jakarta Sans** for titles (SemiBold; italic accent words use *SemiBold Italic*; the Welcome frame also uses **Bold**, added in 1.17). **Inter** for text (12 and 14 px, Regular, Medium, SemiBold). Small uppercase labels are 12 px, letter spacing 0.6. |

Put the fonts in `assets/fonts` (both are free). Export the icons from Figma as SVG into `assets/icons`. The Figma download links expire after 7 days, so save the files in the project. The 4 icons of the bottom bar are there since 0.7 (`nav_home.svg`, `nav_events.svg`, `nav_playlists.svg`, `nav_profile.svg`).

**In the code (made in 0.6):** the fonts are in `mobile/assets/fonts` (Inter 4.1 and Plus Jakarta Sans 2.7.1: 5 files, and a 6th, Plus Jakarta Sans Bold, added in 1.17 for the Welcome page; their license texts and a README) and are registered in `mobile/pubspec.yaml`. The text styles are in `mobile/lib/app/theme/app_text.dart`: the Figma style `Title/22/SemiBold` is `AppText.title22`. `AppTheme` puts them in the Material text theme, so the top bar, the buttons and the text fields use them too. The page `/dev` shows every style with its numbers. The test `app_text_test.dart` compares the code with a snapshot of the Figma styles read on 2026-10-19. We also compared 5 real Figma texts with the same texts in Flutter, and the sizes were the same (1 px more or less is only anti-aliasing).

Figma has 22 text styles. Most of them are the same font, size and weight with another line height, so `AppText` has 11 styles. If a page needs another line height, write `AppText.body14SemiBold.copyWith(height: 20 / 14)` (the line height divided by the font size). *Auto* means that Figma lets the line follow the font (about 1.21 times the font size). The normal `AppText` style has a taller line, so use `.copyWith(height: 1.21)` only when a box must be exactly as high as in Figma. The numbers are text pieces in Figma (Page 1 and the Components page).

| Figma text style (after `Music Room/`) | Used | In Dart |
|---|---|---|
| `Title/28/SemiBold — 36 tracking -0.5` | 10 | `AppText.title28` |
| `Title/28/SemiBold Italic — 36 tracking -0.5` | 10 | `AppText.title28Italic` (one accent word, for example "together.") |
| `Title/28/SemiBold — Auto tracking -0.7` | 1 | `AppText.title28.copyWith(letterSpacing: -0.7)` |
| `Title/22/SemiBold — 28 tracking -0.5` | 64 | `AppText.title22` |
| `Title/18/SemiBold — 28 tracking -0.5` | 14 | `AppText.title18` |
| `Title/18/SemiBold — 26` | 0 | not used in Figma (use `AppText.title18`) |
| `Body/14/Regular — 22` | 90 | `AppText.body14` |
| `Body/14/Regular — Auto` | 6 | `AppText.body14` |
| `Body/14/Medium — 22` | 16 | `AppText.body14Medium` |
| `Body/14/Medium — 20` | 2 | `AppText.body14Medium.copyWith(height: 20 / 14)` |
| `Body/14/Medium — Auto` | 6 | `AppText.body14Medium` |
| `Body/14/Semi Bold — 22` | 92 | `AppText.body14SemiBold` |
| `Body/14/Semi Bold — 20` | 30 | `AppText.body14SemiBold.copyWith(height: 20 / 14)` (button text) |
| `Body/14/Semi Bold — Auto` | 2 | `AppText.body14SemiBold` |
| `Body/12/Regular — 18` | 148 | `AppText.body12` |
| `Body/12/Medium — 18` | 139 | `AppText.body12Medium` |
| `Body/12/Medium — 20` | 34 | `AppText.body12Medium.copyWith(height: 20 / 12)` |
| `Body/12/Medium — Auto` | 23 | `AppText.body12Medium` |
| `Body/12/Medium — 18 tracking 0.8` | 6 | `AppText.body12Medium.copyWith(letterSpacing: 0.8)` |
| `Body/12/Semi Bold — 20` | 37 | `AppText.body12SemiBold` |
| `Label/12/Medium — 16 tracking 0.6` | 48 | `AppText.label` (type the text in capital letters) |
| `Label/12/Medium — Auto tracking 0.6` | 4 | `AppText.label` |

**Shadows (found in the Phase 0 check, 0.11).** Figma has no shadow styles, only shadows written on the nodes. They are in `mobile/lib/app/theme/app_shadows.dart` (`AppShadows.card` and `AppShadows.bottomBar`). A Figma blur number cannot be copied into Flutter: Figma (like a web page) blurs with a sigma of *blur ÷ 2*, and Flutter makes its sigma with `0.57735 × blurRadius + 0.5`. So `AppShadows` turns the number with `_radius(figmaBlur)` (Figma 12 gives 9.5, Figma 20 gives 16.5). Before 0.11 the code had 6 and 10, which blurred about 40% too little. A new shadow: read its x, y, blur and color in Figma, then add it to `AppShadows` with `_radius`. Values now: cards `0 4 12` at 15% black, large primary button `0 5 14` in the color `effect/teal-glow` (the cyan glow), bottom bar `0 -4 20` at 40% black (the bar also has a background blur of 24 in Figma, which is `ImageFilter.blur(sigma: 12)` in Flutter).

### 4.4 Rules for the whole app

1. **Server address is a setting** (saved on the phone). Default is by platform (see 2.5).
2. **Every request** carries `X-Client-Platform`, `X-Device-Model`, `X-App-Version` (made in 0.9: `createDio` puts them in the base options of Dio).
3. **Tokens** are kept in secure storage (made in 1.9) and a Dio interceptor does the rest (made in 1.13): see 4.2. A Dio interceptor adds the Bearer token and skips it on public calls. On 401 it refreshes **once at a time**, saves the **new** refresh token, and retries. If refresh fails, it logs out.
4. **One error parser** turns `error`, `detail`, or the first field error into a friendly text. (Made in 1.1: `ApiException.from(error)`, see 3.5.)
5. **Live data = REST first, then WebSocket updates.** Reconnect with a short wait that grows. After each reconnect, load again with REST. Show a small "Reconnecting" pill while the socket is down (this is the "Synced" chip in the Home header).
6. **The server decides.** Hide buttons by role to be nice, but always show the server's `error` text if it says no.
7. **Ask for permissions only when needed.** Location is asked only in rooms that use the location license.
8. **Time:** send UTC ISO-8601 (`toUtc().toIso8601String()`). Show local time.
9. **Every list has 3 states:** loading, empty, error.
10. **Do not show fake data.** If the backend has nothing for a design element (for example "142 Followers"), hide it. Fake numbers will look bad in the defense.
11. **Real images come from the API** (`album_art_url`, `avatar_url`). The photos in Figma are only examples. Use a placeholder when the value is empty.
12. **Colors, text styles and shadows come only from `lib/app/theme`** (`AppColors`, `AppText`, `AppShadows`). A test, `test/app/theme/theme_rules_test.dart`, fails when a screen writes `Color(0x…)`, `Colors.…`, a `TextStyle(…)`, a `fontSize:` or a `BoxShadow(…)` by itself (made in 0.11).
13. **A step that adds a plugin or a permission is also checked in the release app.** A debug build hides problems that only a release build has. In 0.11 the release app of Android stayed on the splash screen forever (R8 broke a plugin), and none of the debug checks, the tests or Chrome could see it. So after such a step: `cd mobile && flutter build apk --release --target-platform android-x64`, start the emulator (`make mobile-emulator`), `adb install -r build/app/outputs/flutter-apk/app-release.apk`, open the app and look at Settings > Test connection. `mobile/android/app/build.gradle.kts` keeps R8 off for this reason (a test checks it).
14. **Emails are always sent without spaces and in lower case** (`cleanEmail` in `mobile/lib/data/auth_repository.dart`). The backend compares emails letter by letter (gap G18): `Maya@studio.cc` and `maya@studio.cc` would be two accounts, and a capital letter in the domain of an existing email (`alice@42.FR`) crashes it with a 500. Every call that sends an email (register, resend, log in, forgot password) uses this function.
15. **A provider that loads from the backend turns off the automatic retry of Riverpod 3** when the user must see the problem at once and press *Try again*: `retry: (retryCount, error) => null` on the provider (see `myProfileProvider`). Without it Riverpod builds a failed provider again by itself, up to 10 times with longer and longer waits, and the page shows a spinner for about half a minute while the backend is off. (Found in 2.8.)
17. **A provider that waits for another provider that failed gets a `ProviderException`, not the problem.** Riverpod 3 wraps it (`ProviderException` of `package:flutter_riverpod/misc.dart`). A page that shows `ApiException.from(error).message` would say *Something went wrong* instead of *Can't reach the server*. `FriendsController.build` catches it and throws the inner problem again. (Found in 2.12 in a real Chrome: the widget test only looked for *an* error.) Also: `ref.watch(otherProvider.selectAsync((p) => p.id))` loads again only when that one value changes (saving the profile does not load the friends again).
16. **An answer that comes late must not reach the next user.** `ref.mounted` is still `true` when a provider is built again (a log out and a log in as another user, or a new server address), so a call that started for the first user could put its answer in the state of the second one. A notifier that keeps the data of the user counts its builds (`_builds` in `MyProfileController`), a call keeps the number of the build that it started in, and it drops its answer when the number moved. (Found in 2.10 by the test of `save`; `reload()` of 2.8 had the same hole.)

### 4.5 Routes

| Route | Page |
|---|---|
| `/` | The splash page: the logo while the saved login is checked (made in 1.14). The guard sends the user away as soon as the check is over. |
| `/welcome`, `/login`, `/register`, `/verify-email`, `/forgot-password`, `/reset-password`, `/password-updated` | Auth |
| `/home`, `/events`, `/playlists`, `/profile` | The 4 tabs (bottom bar + mini player) |
| `/events/create`, `/events/create/review` | Create room, step 1 and 2 |
| `/events/:id` | Live room |
| `/playlists/:id`, `/playlists/:id/members` | Playlist editor, members |
| `/player` | Now Playing (full screen) |
| `/profile/edit`, `/profile/friends`, `/profile/:userId`, `/settings` | Profile area |
| `/devices` | Delegation (later) |
| `/search-track` (modal) | Track search. Gets a "where to add" value: event or playlist. |

**The route guard (made in 1.14).** `routeGuard` (`mobile/lib/app/router/route_guard.dart`) is a plain function: it gets the `LoginStatus` (`checking`, `signedIn`, `signedOut`, from `loginStatusProvider`) and the address that the user wants, and says where to go. **While the app checks the login** (`checking`) every address goes to the splash page `/`, with the wanted address written in it (`/?from=%2Fevents`). **When the check is over** the splash page sends the user on: to the address in `from` (so a reload of the browser on `/events` stays on `/events`) or to Home, and the rules below still apply to that address. **A user who is signed out** may open Welcome, Log in, Register, Verify email, Forgot password, Reset password, Password updated, Settings (the server address lives there, and it is needed before the first log in) and the style guide. Every other address, and any address that the app does not know, goes to `/welcome`. **A user who is signed in** may open everything except the pages of the account (Welcome, Log in, Register, Verify email, Forgot password, Reset password, Password updated): those go to `/home`. Only an address that starts with one `/` is accepted in `from` (never `https://…` or `//host`). The router looks at the page again each time the status changes, so a user who logs in leaves Log in at once, and a user whose login dies (any call, any page) lands on Welcome. Forgot password joined these pages in 1.15, and Reset password and Password updated in 1.16.

**In the code (made in 0.7):** the addresses are written once in `mobile/lib/app/router/app_routes.dart` (`AppRoutes.events` is `/events`). The router is `createRouter()` in `app_router.dart`: the 4 tabs are a `StatefulShellRoute.indexedStack`, so each tab you opened stays alive and keeps its place. `main_shell.dart` is the frame with the bottom bar (`lib/shared/widgets/app_bottom_bar.dart`). The 4 tab pages are empty (`PlaceholderPage`). In Chrome the address is clean (`/events`, not `/#/events`) because `main()` calls `usePathUrlStrategy()`. The plain address `/` goes to `/home`, and `/dev` is the style guide (not in the release app).

Two things to remember for the next pages:
- **`context.go` changes the browser address, `context.push` does not.** go_router only shows the address of the pages that `go` opened. Use `go` for pages that must have a real address (like `/events/:id`). Use `push` only for short-lived things (a dialog or a bottom sheet).
- **The router is made once.** Hot reload (`r`) shows a change in a page or in the bar, but a change in `createRouter` needs a restart (`R`).
- **A page that needs a value gets it in its address** (made in 1.7): `/verify-email?email=maya%40studio.cc`, built by `AppRoutes.verifyEmailFor(email)` and read with `state.uri.queryParameters['email']`. So a reload of the browser keeps the value. `extra` is lost on a reload, so use it only for things that can be lost.

The bottom bar has no mini player yet. In Figma the mini player sits above the tabs inside the same blurred background (Phase 3). The bar is 68 pixels high (4 + 64), plus the safe area of the phone. The icons are the SVG files in `mobile/assets/icons` (from the Figma nodes `1:1079`, `1:1084`, `1:1089`, `1:1094`). One file per icon is enough, because Figma uses the same shape for the open and the closed tab and only the color changes (`#5FA8B3` or `#BBC6CA`); the code paints it with `colorFilter`. We compared the bar with Figma for the 4 states: the biggest difference was 1 pixel.

### 4.6 Problems inside the Figma file

Fixed in Figma on 2026-10-17:
- Header titles ("Music Roon", and the cut titles on Live Room and Delegation). The empty logo placeholders in the 7 headers were removed.
- The **Apple** button on Welcome is now **Facebook** in Figma (the backend only knows Google and Facebook). **Since 2026-10-22 the app has no Facebook button**: there is no Facebook sign-in behind it (decision D2). The Google button is alone and as wide as the block (350 pixels instead of 169).
- "Invited Circle Only" now says *only invited people can vote on upcoming tracks*.
- Text that was cut off: the Playlist Editor title (now ends with "…") and sync banner, the Welcome teaser card, the Create Room geofence line, and the Delegation standby device (its badge now wraps under the name). Some sample texts were shortened to fit.
- Create Room step 2: the Edit / Launch buttons are now a real **bottom action bar** (same style as the other bottom bars), and the Launch label is one line.
- Button label colors, banner link contrast, and badges that wrapped onto two lines.
- The Google logo is colored everywhere. The italic accent words use Plus Jakarta Sans. The eyebrow labels are 12 px like the original design. The avatar button is hidden on the pre-login pages.
- Colors on the original screens are bound to the Figma variables (only the green "Live / Public" pill colors are still fixed values). Transparent overlays keep their original opacity.

Still open (on purpose):
- Chips and cards cut at the right edge on Events Discovery, Home and Playlists Library are **sideways-scrolling rows**. Build them as horizontal lists.
- The Welcome teaser card ("Now streaming nearby") needs a login to read real data (see 5.1).
- Error, warning and info banners all look similar in the teal theme (see 4.3).
- The 11 original frames (`1:*`) use raw text values, not the Figma text styles: about 500 text pieces (for example Inter Medium 12 px with letter spacing 0.24, where the style has 0). The 30 new frames (`17:*`) and the Components page use the 22 styles (782 pieces). In Flutter we use the nearest `AppText` style (see 4.3), and the difference is a pixel or two. For example, the names in the bottom bar are Inter Medium 12 px with line 16 and letter spacing 0.24 (no style), so the bar writes `AppText.body12Medium.copyWith(height: 16 / 12, letterSpacing: 0.24)`. A few sizes have no style at all: 9, 10 and 11 px (pills, avatar letters), 16 px, and some Bold text. We decide for each one on the page that needs it: use the nearest style, or add a style in Figma and in `AppText`.
- The Figma Server card (Settings) has no *Save* or *Use default* button: it has *Test connection* and a *Connected* pill. The plan adds Save and Use default (0.8), and the app copies the look of the two small buttons of Figma (cyan for Save, dark grey for Use default). The Text field component has an error border but no error message, so the app writes the message under the field in the helper-text style, with the error color. The Figma top bar has a profile button on the right: it comes with the real top bar (1.4).
- Figma has no pill for *Can't reach the server* (only the green *Connected* one). In 0.9 the app uses the error colors of the design (`text/error` on `surface/error`) with the *x* icon of the pill `17:50849`, and a neutral *Testing…* pill with a small spinner. In the teal theme this "error" looks like an info pill (see 4.3). If you want it to look different, add the pill variants in Figma first.
- Figma draws the buttons only in their normal look: no *pressed*, *disabled* or *loading* look. In 1.2 the app chooses them (see 4.7). If the designer wants other looks, draw them in Figma first.
- The Figma Text field has an error *line* but no error *message*, no *disabled* look and no crossed eye (only the open eye). In 1.3 the app adds the message (under the box, error color), the 40% disabled look (like the buttons) and the crossed eye of the same icon set (`eye_off.svg`, from lucide, drawn in the style of the other icons).
- The Figma Top bar has 3 variants: *01* (back arrow, title, profile button), *02* (title and a text action *Save* on the right) and *03* (a down arrow instead of the back arrow, for a page that slides up). 1.4 builds the common part (back arrow, title, a free place on the right) and the profile button. The *Save* action was built in 2.9 for the Edit profile page (`TopBarTextAction`); the down arrow was built in 2.3 for the Change password sheet (`AppTopBar(backIconAsset:, backLabel:)`, the icon `chevron_down.svg`). Figma has no pressed look for the two icon buttons: ours is the same veil as the buttons.
- **The logo of the Splash frame (`17:48873`) is drawn wrong.** The three parts of the *Broadcast* sign (two pairs of arcs and a dot) are vectors with wrong scales: Figma draws them small (about 22 × 15 pixels instead of the 32 × 24 that the frame says) in the top left of the 64 × 64 tile. The Welcome frame (`1:2517`) has the same logo, drawn right: centered, `((•))`. In 1.14 the app draws the sign centered, with the sizes that the Splash frame gives (arcs 32 and 16 pixels wide, a dot of 4, a line of 2). If you prefer the wrong one, tell me; better, fix the vectors in Figma.
- **The Welcome frame (`1:2487`) is one of the first frames of the design** (raw text values and some different colors). It has a **Bold** headline and a Bold *Music Room*, letter spacings like 0.14 and 0.35 on its buttons, its Google and Facebook buttons (we only build Google, D2) in `surface/chip` (the newer Register and Log in frames use `surface/card`), and the text of *OR CONNECT WITH* in `text/muted` with 16 pixels around it (14 on the newer frames). In 1.17 the app copies each frame as it is (the shared widgets got options for this, see 4.7). The layer *Overlay* on the picture of the teaser card uses the **overlay blend mode** in Figma. The shadow of the big picture card is cut at the sides by its container in Figma; in the app it fades into the side margins (about 1 level of 255 darker there).
- **The Reset password page of Figma (`17:48821`) has no message for two passwords that are not the same.** In 1.16 the app adds one under the second field: *The passwords do not match.* The same frame has no look for a wrong code either: the app shows the message of the backend under the code field, in the error color of the other fields.
- **The Change password sheet of Figma (`17:49383`) draws only the empty form.** It has no message for a wrong current password, no banner for a problem of the network, no look while the app waits, and the button is only drawn active. In 2.3 the app adds: the message under the first field (the same error look as the other fields), a banner between the last field and the button (20 pixels above it), a spinner on the button, and the pale button until the 3 values are fine (the same rule as Reset password). The sheet component is **"hug content, minimum height 644"** in Figma (the other sheets: 744): the app does the same, so it starts 200 pixels under the top of an 844 pixel screen and grows when it needs room. The page behind the sheet in the Figma frame is a drawing of Settings (*App context*, with a title *Settings* that the real page does not have), so only the sheet itself is compared. The sheet's top bar has the **profile button** that Figma draws; it opens the Profile tab, like the same button of the Settings page.
- **The Profile frame of Figma (`1:1569`) is one of the 11 original frames** (raw text values, names like *Container*). Three things in it are made another way in the app. (1) The two buttons of the persona card *hug* their text in Figma (151 and 150 wide, with 10 pixels left free on the right of the card): the app makes them two equal halves of the card (155 each, 8 apart), which fills the row. (2) The header is 85% see-through over the page with a blur: the app's header has the color of the page, which looks the same until the page scrolls under it. (3) The header picture and the card picture are two different files in Figma (the first one is the face closer): the app has two sample files for them until the page is live. The small sliders icon next to *Information Access Layers* has no job in the plan, so it is not drawn.
- **The two other layers of the Profile frame (`1:1681` and `1:1735`).** Figma fills the *Friends-Only Circle* card with a list of recent rooms and the switch *Nearby Proximity Radar*, and the *Private Vault* card with the connected sound systems and a link to the delegated control. The backend has none of this (G14), and the plan table 5.10 says that the 3 layers are `public_bio`, `friends_only_bio` and `private_notes`. So in 2.7 the app puts the text of the layer in the dark box (the same box as the public bio), and keeps the title row (icon, title, small line, pill) of Figma. Three more changes: the small line of the Private Vault says *Private notes & account security* (Figma: *Hardware routes & authenticated credentials*, which promises the devices); the button *Verify* of the email row is a green pill *Verified* (an email that is not verified cannot log in, so the button would never be there); and the two greens of the *Friends Only* pill are plain values of the original frame, so they are two colors apart from the Figma variables (`AppColors.surfaceSuccessDeep` `#284F2A` and `AppColors.textSuccessSoft` `#94C091`). The icon squares are 28 x 28, 22.39 x 28 and 22.88 x 32 in Figma (a trace of how the frame was exported): we copy them.
- **The Profile frame has no look for loading, for a problem, or for an empty text.** In 2.8 the app uses: a cyan spinner under the gear (a screen reader says *Loading your profile*), the error banner of the app with the link *Try again* (the `AppBanner` that the Log in page uses), and a short sentence in the muted color in the dark box of a text that was never written (*No bio yet.*, *Nothing shared with friends yet.*, *No private notes yet.*) and in place of the chips (*No genres yet.*).
- **The Edit profile frame (`17:48887`) draws only the filled form.** It has no look for loading or for a problem when the page opens, no look for *Save* while the app waits, no error messages (an empty name, a picture address that is not valid), no look for typing a new genre (the dashed button *+ Add genre* is only drawn at rest), and no *saved* message. In 2.9 the page opened by its address shows what the Profile tab shows under its top bar (a cyan spinner, or the error banner with *Try again*), without *Save*; the rest comes with 2.10. **The counter `103 / 300` and its limit are the phone's**: the backend has no limit for `public_bio`. The 6 **suggestions** (*House*, *Jazz*, *Lo-Fi*, *Synthwave*, *Hip-Hop*, *Techno*) are fixed in the app, and the ones that the user already has are left out (the case does not matter). The Figma photo is a picture; the app draws the picture of the user, or the person icon when there is none. **The dashed line of *+ Add genre*** has the dashes (4), the holes (4), the color and the thickness of Figma, but the pattern starts at another place on the line (a few pixels away), so a picture difference of that thin line is about 5 of 255; the app also stretches the pattern by less than a pixel per dash so that a whole number of dashes fits, because without it the two ends of the line met in one dash that was twice as long. The Figma *Email* field has a lock of 16 and a line under it (*You cannot change your email.*); the field is `AppTextField(isLocked: true)`.
- **The Edit profile frame draws no input for a new genre, no look while it saves and no error.** In 2.10 the app chooses. *+ Add genre* opens a small sheet (`AddGenreSheet`: the frame of the Change password sheet, one field *Genre name* with the hint *Deep House*, and the big button *Add genre*, pale until the name is fine: it is written, it has 30 characters at most, and the user does not have it yet, whatever the case). While the backend works, the big button shows a spinner, the top *Save* and the fields are pale, and the arrow, the chips and *+ Add genre* wait. A field that the backend refuses shows its message under the field (the look of the other forms); any other problem (no network, a crash) shows an error banner just above the big button, inside the bar, so it is in sight wherever the page is scrolled. A good save shows the snack bar *Profile saved.* and opens the Profile tab. There is no *Discard changes?* question (Figma has none): the arrow drops the changes.
- **The Friends frames (`17:48989` and `17:49185`) have no way in, and the empty frame says *Friends 12*.** Nothing in Figma opens the Friends page (the *Followers* number of the Profile frame is hidden, G13). In 2.11 the app adds a row *Friends* (a small icon, *Friends*, the line *Your friends, requests and people to add*, an arrow) at the end of the *Friends-Only Circle* card of the Profile tab, in the dark box of the row *Account Security Email*: it is the place where Figma has the switch *Nearby Proximity Radar*, which the app does not draw. The empty frame keeps the tab *Friends 12* of the other frame by mistake: the app says *Friends 0*, so the other tabs move by 3 pixels. The Figma rows have photos; the app draws the picture of the user, or the person icon. The rows do nothing until 2.16 builds the page behind them; the button *Find people* of the empty state opens the tab *Find people* since 2.15. The search box of the frame has no look for *no result*: in 2.12 the app says *No friends match your search.* in one muted line (Body/14, `text/muted`, centered) under the box.
- **The Requests frame (`17:49050`) has no empty look, no look for a problem and no Sent frame.** In 2.13 the app chooses: with no request the line under the tabs says *You have no friend requests.* (and no card); a problem of *Accept* or *Reject* is told in a snack bar with the sentence of the app, and the card stays; while the answer goes, both buttons of that card are pale. The tab *Sent* has the cards of *Requests* with no buttons and the small line *Sent 3d ago*; it shows only the requests that nobody answered (a request that was accepted is a friend, and one that was refused is not shown: the sender is not told). The Requests cards have no shadow in Figma (the rows of the Friends list have one). The tab *Requests* has a number only when somebody waits.
- **The Find people frame (`17:49097`) draws only the filled search.** It has no look for the empty box, for the wait, for *nobody found* and for a problem. In 2.15 the app chooses: before the first search one muted line, *Search for people by name or email.*; while the call runs the cyan spinner; with no result *No people match your search.*; with a problem the error banner with *Try again* (like the other tabs). A problem of *Add friend* is told in a snack bar, and the button comes back. The 3 states of the right side of a card are in Figma (*Add friend*, *Request sent*, *Friends*); the 4th, a person who **asked the user**, has no frame: the app shows the cyan button *Accept* (the same call as in *Requests*). The Figma photos are pictures; the app draws the picture of the person, or the person icon. The search value *a* and the number *Friends 12* of the frame are samples: the app shows the real text and the real numbers.
- **The titles sit 1 pixel higher in the app than in Figma.** Measured in 1.5 on the Register page in a real Chrome: the Inter texts are on the same line as in Figma (within 0.2 pixel), the boxes and the colors are exact, but *Join the room* (Title/28) and the title of the top bar (Title/22) are exactly 1 pixel higher, with the same size and shape. The most likely cause is in the font file: the Plus Jakarta Sans of the app (version 2.7.1, from the font's own repository) has the vertical numbers ascent 972 / descent 228, and the Google Fonts build (Figma gets its Google fonts from there) has 1038 / 222, which puts the letters a little lower in their line (about 0.8 to 1 pixel for these two sizes). We did not change anything: it is below what the eye sees. A fix, if you want it later: use the Google Fonts file (a variable font), or move the 4 Title styles down by 1 pixel.


### 4.7 The shared widgets (in `mobile/lib/shared/widgets/`)

Small widgets that many pages use. Each step adds its own; a page never builds its own copy.

**Buttons (made in 1.2).** Figma has 3 button components, and we have 3 widgets. All of them are shown, in all their states, on the `/dev` page (section *Buttons*).

| Figma | Dart |
|---|---|
| Primary button, `01 Create account` (350×52, glow) | `PrimaryButton(label: 'Create account', onPressed: ...)` |
| Primary button, `03 Add friend` / `04 Invite a friend` (with an icon) | `PrimaryButton(label: ..., iconAsset: 'assets/icons/user_round_plus.svg', ...)` |
| Primary button, `02 Accept` (small pill, 32 high) | `PrimaryButton(label: 'Accept', size: AppButtonSize.small, ...)` |
| Secondary button, `01 Reject` (small dark pill) | `SecondaryButton(label: 'Reject', ...)` (kind `chip` is the default) |
| Secondary button, `02 Add friend` (small pill, cyan line) | `SecondaryButton(kind: SecondaryButtonKind.outline, ...)` |
| Secondary button, `03 Log out` (big, error color, icon) | `SecondaryButton(kind: SecondaryButtonKind.danger, iconAsset: 'assets/icons/log_out.svg', ...)` |
| Secondary button, `04 Change server address` (big card, **50** high) | `SecondaryButton(kind: SecondaryButtonKind.card, ...)` |
| Social button, `01 Google` (169×48 in Figma, 350 alone on a page; `02 Facebook` is not built, D2) | `SocialButton(provider: SocialProvider.google, onPressed: ...)` |
| the "OR CONNECT WITH" row | `LabeledDivider(label: 'OR CONNECT WITH')` |

- **Width.** A *big* button (and a social button) is as wide as the space it has: put it in a `Column`, or in an `Expanded` inside a `Row` (two social buttons share a row with 12 between them). A *small* button is as wide as its text.
- **The 4 states** (Figma only draws the normal one, the other 3 are our choice): *pressed*, *hovered* and *focused* give the button a veil of the text color (12%, 8%, 12%); *disabled* (`onPressed: null`) is the whole button at 40%; *loading* (`isLoading: true`) shows a small spinner instead of the text, keeps the size of the button, is not pale, and ignores taps. Use `isLoading` while the server works.
- **Long text.** A label that is too long ends with `…` and never breaks the button.
- **The engine.** The 3 widgets are built on `AppButtonBase` (`app_button.dart`), which does the states, the icon and the sizes with Flutter's `FilledButton`. A page never uses `AppButtonBase` itself.
- **Tests.** `app_button_test.dart` runs the same 8 checks (tap, disabled, loading, no spinner, veil, a finger on it, states controller, long text) for 7 kinds of button; the other test files check the look of each (sizes, colors, text style, icon, line, glow).
- **Tests of a page that has a spinner.** A loading button has a spinner that never stops, so `pumpAndSettle` never ends on such a page (the `/dev` page has 5). Use `pumpApp(tester, ..., settle: false)` or `pump(const Duration(seconds: 1))`.

**Text field (made in 1.3).** `AppTextField` is the single-line Text field of Figma (variants 01 to 06, 09, 14). It is shown in all its states on `/dev` (section *Text fields*), and the Settings page uses it for the server address.

```dart
AppTextField(label: 'Email', hintText: 'maya@studio.cc', errorText: emailProblem, onChanged: ...)
AppTextField(label: 'Password', isPassword: true, helperText: 'At least 8 characters')
```

- **What it draws** (from the top): the `label` (Body/12/Medium — 18, soft color), 6 pixels, the box (48 high, radius 12, fill `surface/text-field`, the text 16 from the left and 14 from the right, centered), 6 pixels, then one message: the `errorText` in the error color, or else the `helperText` in the soft color (Body/12/Regular — 18). A 1.5 pixel line is drawn **inside** the edge: cyan (`action/primary`) while the field has the focus, `text/error` while there is an `errorText` (the error color wins over the cyan). The hint is the soft color, the typed text the main color.
- **Password.** `isPassword: true` hides the text (dots) and puts the eye on the right: the open eye (`assets/icons/eye.svg`) says "show", the crossed eye (`eye_off.svg`) says "hide". The whole 40 × 48 pixel area (8 + icon 18 + 14) is the button. A screen reader reads it as a button called *Show password* / *Hide password*. A password never gets spelling help.
- **Other options:** `controller`, `focusNode`, `keyboardType`, `textInputAction`, `autocorrect` (false for an address or an email), `onChanged`, `onSubmitted`, `enabled` (false = the whole field at 40%). `statesController` is only for the style guide (it shows the *focused* look without a cursor).
- **How it is made.** The note of 1.3 in the plan said: "Flutter adds 4 pixels (`inputGap`) on each side of the text, so `contentPadding` is the Figma padding minus 4". We avoided that: the box is our own `DecoratedBox` (48 high) around a plain `TextField` with `InputDecoration.collapsed` (no padding, no line of its own), so the Figma numbers are used as they are, on a phone and on a computer. A tap anywhere on the box, not only on the text, puts the cursor in.
- **Made in 1.8:** the small action inside the box (`actionLabel` + `onActionPressed`: the cyan *Paste* of variant 07, 8 pixels from the text and 14 from the edge, a button 48 high, a real button for a screen reader) and `autofocus` (the cursor is in the field at once, so the cyan line shows). `/dev` has a sample.
- **Not made yet** (the later steps that need them add them): the lock icon of a field that cannot change (10), the multi-line fields (11, 15, 16) and the search field with its clear button (12, 13).
- **Tests.** `app_text_field_test.dart` (the look, the focus line, the messages, the eye, typing, disabled) and the Settings tests (the box is 48 high with the text at 16 / 14 / 13, on both platforms).

**Top bar and banner (made in 1.4).** Both are shown on `/dev` (section *Top bar and banners*), and the Settings page uses the top bar.

```dart
AppTopBar(
  title: 'Create account',
  onBack: () => context.pop(),
  trailing: TopBarProfileButton(onPressed: () => context.go(AppRoutes.profile)),
)
AppBanner(kind: AppBannerKind.error, message: 'Wrong email or password.')
AppBanner(kind: AppBannerKind.warning, message: 'Your email is not verified yet.', linkLabel: 'Verify now', onLinkPressed: _verify)
```

- **`AppTopBar`** (Figma Top bar): 64 high, 20 on each side. On the left a 44 × 44 back button (dark grey, radius 12, the arrow `chevron_left`), then the title block, then a 44 × 44 place on the right for `trailing`. The title block is `MUSIC ROOM` (the label style, soft color) above the title (Plus Jakarta Sans SemiBold 22, centered). The two places are always 44 wide, even when empty (`onBack: null`, no `trailing`), so the title stays in the middle of the screen. **A title that is too long ends with `…`** (one line, never cut in half).
- **`TopBarProfileButton`**: a cyan circle of 32 with a person (`user_round.svg`), in a 44 × 44 area that reacts to a tap. Both icon buttons are real `IconButton`s: keyboard, mouse, a name for the screen reader (*Back*, *Profile*, also the tooltip), and the same pressed/hovered/focused veil as the buttons (`withStateVeil` in `app_button.dart`).
- **`AppBanner`** (Figma Banner): 12 inside, radius 12, an 18 icon, 10 pixels, then the message (Body/12/Regular — 18). As wide as the space it has, as high as the message needs (42 for one line, 66 with a link). Four kinds: `error` (dark teal `surface/error`, light-blue text and icon), `warning` (`surface/warning-tint`, triangle icon, normal text), `success` (`surface/success-tint`, green text and icon), `info` (`surface/chip`, cyan icon, normal text). An optional cyan link under the message (`linkLabel` + `onLinkPressed`, Body/12/Medium — 18). A screen reader says the message when the banner appears (`liveRegion`).
- **Icons** (from Figma): `circle_alert.svg` (error and info, tinted), `triangle_alert.svg`, `circle_check.svg`, `user_round.svg`.
- **Tests.** `app_top_bar_test.dart` (layout, texts, the long title, both buttons, the veil) and `app_banner_test.dart` (the 4 kinds, the link, long messages, the live region).
- **Test trap.** A button that also has a tooltip hears the finger only after 100 ms (the tooltip listens for a long press too), so a test that holds a finger waits `pump(const Duration(milliseconds: 150))`.

**More shared widgets (made in 1.8 and 1.11).** `TextWithLink(text, linkLabel, onPressed)` is a short sentence that ends with a cyan link, centered (*Already have an account? Log in*, *New here? Create account*): one `Text.rich`, and only the link has a tap (a `TapGestureRecognizer` that the widget throws away itself). `SocialSignIn(onGoogle, isLoading, googleWeb)` is the line *OR CONNECT WITH* with the Google button (350 × 83; it had the Facebook button next to it until 2026-10-22, D2); Register and Log in use it. `linkButtonStyle` is the look of a small link that is a button (*Forgot password?*, *Resend email*, *Use a different email*): cyan, Body/12/Medium, 18 high, pale when disabled. `AppTextField` has an action (*Paste*), `autofocus` (1.8) and `hasError`: the error line without a message under the box (1.11, for the *wrong password* page of Figma).

**`PageIntroduction` (made in 1.15).** `PageIntroduction(title: 'Join the ', accent: 'room', copy: '...')` is the "Introduction" frame of Figma: the title (Title/28) with its last word in italic cyan, 10 pixels, then the text (Body/14, `text/soft`). Register had its own private copy; it moved here when Forgot password needed the same thing (Reset password in 1.16 will too). Both texts are on the left. Since 1.16 the text is optional (*Welcome back* on Log in and *A fresh start* on Reset password have only the title: Log in's private title moved here too), and the widget is only as high as its texts. A test (`page_introduction_test.dart`) checks the 10 pixels, the styles and the colors.

**Options added in 1.17 for the Welcome page (the defaults are the looks of the components, so no other page changes).** `LabeledDivider(color, gap)`, `SocialButton(background)`, `SocialSignIn(dividerColor, dividerGap, buttonBackground)`, `PrimaryButton(gap, letterSpacing)` and `SecondaryButton(gap, letterSpacing, iconColor)`.

**`StatusPill` (made in 2.1).** `lib/shared/widgets/status_pill.dart`: the small round label of the design (10 pixels at the sides, 4 above and below, 5 between the icon and the text, 26 high). `StatusPill.success(text: 'Linked')` is the green one with a check; any other color and icon can be given (the error pill of the Server card). `liveRegion: true` makes a screen reader say a result that appears by itself. **Since 2.9 a text that is too long for the space ends with `…`** (one line): a genre with a very long name overflowed the pill before.

**The parts of the Edit profile page (made in 2.9).** `TopBarTextAction(label:, onPressed:)` (in `app_top_bar.dart`) is the word on the right of the top bar (*Save*, Figma variant *02*): cyan, Inter Semi Bold 14 with a line of 17, in a place of 44 × 44 (round corners of 12 for the press); `onPressed: null` makes it pale (40%). `DashedButton(label:, onPressed:)` (`dashed_button.dart`) is the wide pill with a dashed line (*+ Add genre*): 38 high, as wide as its space, the line of 1 pixel inside the edge (`DashedPillPainter`: dashes of 4 and holes of 4, stretched by less than a pixel so that a whole number of dashes fits around the pill), the text in cyan (Inter Medium 12); `onPressed: null` makes it pale. `AppTextField` has 4 new parameters: `isLocked` (the text shows and cannot be changed, a lock of 16 on the right, the field looks normal: it is a fact, not a field that is off), `minLines` and `maxLines` (more than one line makes a **text area**: a box of 94 at least, 12 above and under the text, 16 on the left and 14 on the right, the text starts at the top, it grows with the text up to `maxLines` and then scrolls, the multiline keyboard and the new line key), and `maxLength` (the field cuts the typing; it shows **no counter** itself, a page that wants one writes it). Seven outline icons were added to `assets/icons/` (`globe_20`, `globe_12`, `users_20`, `users_12`, `shield_check_20`, `lock_keyhole_12`, `lock_keyhole_16`).

**`AppBottomSheet` (made in 2.3).** `lib/shared/widgets/app_bottom_sheet.dart`: the frame of a sheet that comes up from the bottom (Figma: *Bottom sheet*), and `showAppBottomSheet<T>(context:, builder:)` that opens it (`isScrollControlled` and `useSafeArea`; it gives back what the sheet closes with, or `null` for the arrow, the dimmed page, the back button or a swipe). The look (card color, round top corners of 24, no shadow, the page behind covered by `overlay/dimmed`) is `AppTheme.bottomSheetTheme`. `AppBottomSheet(title:, minHeight:, child:, onClose:, trailing:)` draws: 12 pixels, the handle (40 × 4, the soft text color at 50%), 6, the top bar (64, with the arrow that goes down, called *Close*, and `trailing`), 6, then the `child` in a scroll view with the space of Figma around it (24 above, 20 at the sides, 32 under) and 24 at the bottom (plus the line of the home button). It is as high as its content and **at least `minHeight`** (644 for Change password, 744 for the other sheets of the design); when the screen is too short, or the keyboard is open, it stops where the room stops and the child scrolls. A sheet that must not close for now puts a `PopScope(canPop: false)` inside: the arrow and the dimmed page then do nothing. (A swipe down still closes it: Flutter does not ask the `PopScope` for that.)

**The parts of the Friends page (made in 2.11).** `AppTabBar(labels:, selectedIndex:, onSelected:)` (`app_tab_bar.dart`): a row of text tabs spread over the width, each one 30 high (Inter Medium 12 with a line of 20), the open one cyan with a line of 2 inside its bottom edge, the others soft grey; without `onSelected` a tap does nothing (the page of that tab is not built); a screen reader hears buttons and which one is open. `EmptyState(iconAsset:, title:, message:, actionLabel:, onAction:)` (`empty_state.dart`): 44 above, a round badge of 96 in the chip color with an icon of 40 in cyan, 20, the title (Title/22, centered), 10, the sentence (Body/14, soft), 20, the big button, 44 under it; no `actionLabel` means no button. `PersonRow(name:, image:, onTap:)` (`person_row.dart`): the row of a list of people, 350 x 76, card color, corners of 12, the shadow of the cards, the picture (44), the name (Semi Bold 14, one line, `…` when too long) and an arrow of 18; without `onTap` it does nothing. `AppTextField(leadingIconAsset:)` puts an icon of 18 (soft) before the text, 16 from the edge and 10 before the text (the search box); a field without `label` has nothing above the box. `Person` (`lib/data/person.dart`: id, name, picture address) is what the Friends pages need of another user. New icons: `search.svg`, `users_40.svg`.

**More parts of the Friends area (made in 2.13).** `SmallPillButton(label:, kind:, onPressed:)` (`small_pill_button.dart`): a round button 32 high as wide as its text (12 at each side, Inter 12 with a line of 20), in 3 looks: `primary` (cyan, dark Semi Bold text: *Accept*), `chip` (the chip color, light Medium text: *Reject*) and `outline` (a line of 1 in cyan, cyan Semi Bold text: *Add friend*, 2.15); `onPressed: null` makes it pale (40%). `timeAgo(time, now:)` (`lib/core/format/time_ago.dart`): `Just now`, `5m ago`, `2h ago`, `3d ago`, `2w ago`, `4mo ago`, `1y ago`. In `lib/features/friends/`: `FriendsTabs` (the 4 tabs with their numbers), `RequestCard` (the person with a small line, and the buttons when there are some), `RequestsView`, `SentView`. In `lib/data/`: `FriendsData` (all the rows, and `friends`, `received`, `sent` made from them) and `Friendship.createdAt` / `withStatus`. **Added in 2.15:** `PersonCard`, `FindPeopleView` (in `lib/features/friends/`), `AppTextField(clearable: true)` (a small x that empties the box; the box of *Friends* has it too), and in `lib/data/`: `UserProfile` (another user: name, picture, public bio, genres, and `friendsOnlyBio`, which is `null` unless the backend sent it), `PeopleRepository.search`, `FriendsRepository.sendRequest`, `FriendsController.sendRequest`, and `FriendsData.relationTo` / `requestFrom` / `withRow` with the enum `Relation` (`none`, `friends`, `requested`, `asked`).

**`AddGenreSheet` and the rules of the Edit profile page (made in 2.10).** `showAddGenreSheet(context, existing:)` (`lib/features/profile/add_genre_sheet.dart`) opens the sheet and gives back the name without the spaces around it, or `null`. New rules in `lib/core/validation/field_rules.dart`: `displayNameError` also refuses more than 150 characters (the Register page uses it too), `avatarLinkError` (empty is fine, or `http://` / `https://` with a host and no space, 200 characters at most) and `genreNameError(text, existing)`; each rule returns a sentence or `null`, and counts what a person sees as one character (`runes`), like the backend.

**`AppHeader`, `AppAvatar`, `GenreChip` and the *compact* secondary button (made in 2.6).** `AppHeader(title:, trailing:)` (`lib/shared/widgets/app_header.dart`) is the top of a tab page (Figma *Header*, 390 × 64, 20 at the sides): *Music Room* (Plus Jakarta Sans SemiBold 18, tracking -0.45) with a green dot of 8 after it, the name of the page under it (Inter Medium 12, soft), and `trailing` on the right (a picture of 32). The Profile page is the first to use it; Home, Events and Playlists will. Not drawn: the cast icon (delegation, G14) and the dot that says *online*. `AppAvatar(size:, image:)` is a round picture that fills its circle (`BoxFit.cover`); without a picture it shows the person icon on a dark disc. `GenreChip(label)` and `GenreChips(list)` are the small pills of a *Signature Genre Palette* (24 high, 10 at the sides, 6 between them); the Edit page does not use them (its chips have an "x" and are `StatusPill`s, see 2.9 below). `SecondaryButtonKind.compact` is the 40 pixel button with corners of 8 and the light shadow `AppShadows.subtle` (Figma: *Edit Profile*, *Privacy Controls*), with only 8 pixels at the sides so that *Privacy Controls* fits in half of a card. New shadows: `AppShadows.subtle` (`0 1 2` at 5%) and `AppShadows.avatarGlow` (`0 4 20`, cyan at 25%); the cards use the existing `AppShadows.floating`.

**The Google button of the web (made in 1.20).** `SocialSignIn(googleWeb: GoogleWebSignIn(ready, tokens, onToken))` replaces our Google button with `GoogleWebButton` (`lib/shared/widgets/google_web_button.dart`): the button that Google draws, 48 pixels of room, as wide as the column. The real one is `google_rendered_button_web.dart` (it uses `google_sign_in_web`, so it is built only for the web); every other build, and the tests, get `google_rendered_button_stub.dart`, an empty box with the key `renderedGoogleButtonKey`. It is built once for a width (the page may rebuild at every key), listens to the stream of ID tokens, and shows our own button until Google is ready. `googleWeb` is `null` on a phone and when the app has no client ID.

**`readClipboardText()` (made in 1.16).** `mobile/lib/core/clipboard/clipboard_text.dart` reads the clipboard for the *Paste* action of a field (Verify email and Reset password): it gives the text without the spaces around it, or `null` when there is no text or the system refuses (a browser can). Verify email had its own copy of this code. In the tests, `test/helpers/fake_clipboard.dart` (`putOnClipboard`, `breakClipboard`) fakes the clipboard.

---

## 5. Pages drawn in Figma

Each page shows: what it does, the backend calls, what is missing, and notes. IDs like `G9` point to part 7.

### 5.1 Welcome & Auth
Route `/welcome` · Figma `1:2487`

The user sees: a big picture, the logo, "Music sounds better together.", a teaser card ("Now streaming nearby"), the buttons Create account, Log in with Email, Google, and the terms text (Figma also has a Facebook button: dropped, D2).

| User action | Call |
|---|---|
| App starts and tokens are saved | `GET auth/me/` → OK: go to `/home`. 401 (after one refresh): the login is dead, stay here. No network: keep the login and go to `/home`. (Made in 1.14: the splash page does it, see 4.5.) |
| Create account | Open Register (6.1) |
| Log in with Email | Open Login (6.2) |
| Google | The Google SDK returns an ID token → `POST auth/social/ {provider:"google", token}` → `{tokens, user}`. (Real since 1.20 when the app has a client ID; the dev token before. On a phone our button opens the window of Google. **On the web only the button that Google draws can start it**, so Chrome shows Google's button in that place.) |
| Facebook | **Not in the app** (decision D2, 2026-10-22): no Facebook sign-in is behind it. The backend still knows `provider:"facebook"`, nothing uses it. |

Missing: Apple login (the Apple button was replaced by Facebook in Figma, and the Facebook button is not built either, D2). The teaser card needs a login to read events, so make it a fixed picture or remove it. (Made in 1.17: it is a fixed card like in the design, and it does nothing when tapped.)

Notes:
- For social **login**, send no `Authorization` header. (The app does this since 1.18: the sign-in only works for a user who is signed out.)
- While `DEBUG=True`, the backend accepts the fake token `dev-google-token:alice@42.fr`. Use it to build everything before Google Cloud is set up. This is dangerous outside dev (G7).
- Set up the Google SDK with the *web* client ID, or it will not return an ID token.
- **Google Cloud setup (do it once; needed for the real Google sign-in of 1.20).** 1) Go to <https://console.cloud.google.com/> with your Google account and make a project (top bar, project list, *New project*), for example `Music Room`. 2) Open **APIs & Services > OAuth consent screen** (the new name is *Google Auth platform*). Press *Get started*. App name `Music Room`, your email as support email. Audience: **External**. Add your email as contact and finish. The app stays in **Testing**: then only the Google accounts that you add as **Test users** (*Audience* page, *Add users*) can sign in. Add your own Google account there (and the accounts of your teammates). You need no sensitive scope, only the basic ones (`openid`, `email`, `profile`), so Google does not ask to verify the app. 3) Open **Credentials > Create credentials > OAuth client ID**. Application type: **Web application**. Name: `Music Room web`. Under **Authorized JavaScript origins** add **`http://localhost:5000`** and also **`http://localhost`** (Google wants both for a local test). Leave *Authorized redirect URIs* empty. Press *Create* and copy the **Client ID** (it ends with `.apps.googleusercontent.com`; you do **not** need the client secret). 4) Write it in `.env` (git ignores that file): `GOOGLE_CLIENT_ID=<the client ID>`. 5) Start the backend (`make up`) and the app (`make mobile-run`). The Google button of Welcome, Register and Log in is now the one that Google draws (dark, "Sign in", about 40 pixels high): press it, choose your account, and the app opens Home as that account. A new email gets a new account (already verified). Changes in the Google Cloud console can take a few minutes to work. If Google shows *Error 400: origin_mismatch* the origin is not in the list of step 3; if it shows *Access blocked: ... has not completed the Google verification process* your account is not in the test users. **Android (later):** make a second OAuth client of type **Android** in the same project with the package name `com.musicroom.app` and the SHA-1 of the debug key (`keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android`); the app keeps using the **web** client ID as `serverClientId` on Android. **iOS:** needs a Mac, so not now.

### 5.2 Home & Discovery
Route `/home` (tab 1) · Figma `1:779`

The user sees: header (title, cast icon, avatar), "Good evening, Maya" with a "Synced" chip, a nearby-room card with Join, three quick actions (Join Event, Create Room, New Playlist), "Community Queue In Play", "Curated Active Events", "Based on Your Taste", the mini player, and the bottom bar.

| UI | Call |
|---|---|
| Name in the greeting, avatar | `GET auth/me/` |
| Event cards | `GET events/`. The phone sorts and filters them (live now, near me). |
| "Nearby" card and "120m away" | Computed on the phone: GPS against `geo_latitude/geo_longitude` of each event |
| Community Queue card | Take the live event with the most tracks, then `GET events/{id}/queue/` and show the first track (title, artist, cover, `score`) |
| "Based on Your Taste" | `GET playlists/` (public ones, newest first). Real matching by taste is not possible yet: playlists have no genre. |
| Join Event | Go to the Events tab |
| Create Room | Go to `/events/create` |
| New Playlist | Open the create sheet (6.9) → `POST playlists/` |
| "Synced" chip | Local state of the WebSocket |

Missing: listener counts, RSVP counts, a "Live" flag, "Up next in 1:42", "+25 voting" (number of voters), a real beacon (iBeacon is a bonus).

Notes: "Live" means *now is between `time_window_start` and `time_window_end`*. An event with no time window counts as always open. The header, mini player and bottom bar are shared by the 4 tabs.

### 5.3 Events Discovery
Route `/events` (tab 2) · Figma `1:502`

The user sees: a search box, filter chips (Live now, Nearby, Starting soon, Public…), "Live Near You" with Join Room, "Your Invitations" with Accept / Decline, and "Popular Tonight" with RSVP / Request Invite.

| UI | Call |
|---|---|
| All lists | `GET events/` once. Everything below is filtered on the phone. |
| Search | Text match on `title`, `description`, `creator_name` |
| Chips | Live now = inside time window. Nearby = distance from GPS is small. Starting soon = starts in the next 60 min (our rule). Public = `is_public`. |
| Your Invitations | `GET events/invitations/` |
| Join Room / Tune In | Open the live room (5.6). No "join" call exists or is needed. |
| Popular Tonight | Sort by `tracks_count` (there is no listener count) |

Missing (G12): Accept / Decline on invites (an invite already gives access). For now: **Accept** opens the room, **Decline** hides it on the phone only. Also missing: RSVP, Request Invite, listener count, co-hosts, "Lossless", "Up next" countdown, search on the server. Hide the buttons we cannot support.

### 5.4 Create Room — step 1
Route `/events/create` · Figma `1:1098`

The user sees: session title, cover choices with "Upload Custom", description, start and close time, place and radius, Public / Private switch, and 3 voting rules.

| UI | Field sent in `POST events/` |
|---|---|
| Session Title | `title` |
| Atmosphere & Queue Etiquette | `description` |
| Public (Nearby) / Private (Invite) | `is_public` true / false |
| Everyone in Room | both license flags false |
| Invited Circle Only | `requires_invite_license: true` |
| Location + Time Restricted | `requires_geo_time_license: true` plus `geo_latitude`, `geo_longitude`, `geo_radius_meters` (slider, 50 m in Figma), `time_window_start`, `time_window_end` |
| Starts / Closes | `time_window_start`, `time_window_end` (UTC). The server only *enforces* them when the location license is on. |

Missing: cover picture and presets, the "Sonos Arc" hardware, "IoT Active". Hide them, or keep the cover picker as a local-only visual (G12).

Notes: the call is sent at the end of step 2. Get the place from the phone GPS or a map pin. The two licenses are separate flags, so the server also accepts both together.

### 5.5 Create Room — step 2 (review)
Route `/events/create/review` · Figma `1:286`

The user sees: a summary card (name, host, quote, public and perimeter badges), voting rules, hardware anchor, broadcast window, nearby people, and the buttons Edit and Launch Room & Open Queue.

| UI | Call |
|---|---|
| Launch Room & Open Queue | `POST events/` with the step 1 data → 201 → open `/events/{id}` |
| After create (private or invite-only room) | Show the invite picker (6.8) → `POST events/{id}/invite/ {user_id}` for each friend |
| Edit | Go back to step 1 and keep what the user typed |

Missing: "Sonos Arc Master Node", "12 Nearby Audiophiles". Work out "5 Hours Live" from the two times. Put Edit and Launch in a bottom bar (see 4.6).

### 5.6 Live Room Session & Live Voting
Route `/events/:id` · Figma `1:1355`

The user sees: a "LIVE ROOM" chip, title, host, "Public Room", listener count, a big now-playing card (ON AIR, progress, "Suggest Skip 2/5", heart, play/pause), "Suggest a track", the "Up Next" queue with rank, NEXT tag and vote buttons, and a toast like "Julian just voted".

| UI | Call |
|---|---|
| Open the room | `GET events/{id}/` and `GET events/{id}/queue/` |
| Live changes | WebSocket `/ws/events/{id}/` → `QUEUE_UPDATED` (replace order and scores, keep my own `my_vote`) |
| Vote button | `POST events/{id}/tracks/{trackRowId}/vote/ {value:1, latitude?, longitude?}`. Update the UI at once, then use `new_score` and `my_vote` from the answer. Tap again to remove the vote. |
| Suggest a track | Open track search (6.7) → `POST events/{id}/tracks/`. On 400 "already in the queue", scroll to that track and offer to upvote it. |
| Invite (host only) | Invite picker (6.8) → `POST events/{id}/invite/` |

Rules this page must handle (the server checks all of them):
- **Private room:** only the host and invited users can open it. Others get 404.
- **Location license:** ask for GPS here, and send `latitude` and `longitude` with every vote. The phone may disable the button when it is clearly too far, but the server decides. Show its text, for example "You are outside the event perimeter (120m away, max allowed 50m)".
- **Time window:** the server answers 403 outside the window. Show the text.
- **Invite license:** 403 if the user is not invited.

Missing: what is playing now, the position in the song, skip votes (2/5), "who voted", listener count, co-hosts, the ">20 votes priority buffer" (G11, G12). Show the top-ranked track as "NEXT". Decide who plays the audio (D1).

### 5.7 Now Playing
Route `/player` (full screen, opens from the mini player) · Figma `1:1906`

The user sees: room name and listeners, a big cover, title and artist, tags (Lossless, Proximity Rig), progress, shuffle / previous / play / next / repeat, Save to Crate, Share Session, "Up Next in Queue", Suggest a Track, and the output device.

| UI | Call or source |
|---|---|
| Sound | `preview_audio_url` (a **30-second** Deezer preview) played with `just_audio`. The bar can only go to 0:30. |
| Up Next | First item of the event queue (REST, then WebSocket) |
| Save to Crate | Pick a playlist → `POST playlists/{id}/tracks/` with the current track |
| Suggest a Track | Track search (6.7) → `POST events/{id}/tracks/` |
| Share Session | System share sheet with room name and id (no backend) |
| Heart | In an event: vote +1 on the current track. In a playlist: hide it. |
| Shuffle / repeat | Local only |

Missing: skip votes, output device (Sonos, AirPlay), "Lossless" label. Hide them.

Notes: one app-wide player controller (Riverpod) holds the current track and state. The mini player and this page both read it.

### 5.8 Playlists Library
Route `/playlists` (tab 3) · Figma `1:2093`

The user sees: "Crate Library" with counts, New Playlist, tabs (Your Playlists, Shared With You, Recently Edited, Public), a "Recently edited" card with Edit Tracks and Play Crate, a grid of playlists, "Shared with you", and a "Start a collaborative crate" box.

| UI | Call or rule |
|---|---|
| All data | `GET playlists/` once (each playlist already has `tracks`, `tracks_count`, `version`, `updated_at`) |
| Your Playlists | `creator == my id` |
| Recently Edited | Sort by `updated_at` |
| Public | `is_public` |
| Shared With You | Playlists where I am a member but not the creator. **Not possible yet** (G9). |
| Cover | A 2×2 picture of the first 4 `album_art_url` values (the Figma card does this too) |
| Total time | Add up `duration_sec` |
| Lock icon / "Everyone can edit" | `is_public == false` / `requires_license == false` |
| New Playlist / Create Playlist | Open the create sheet (6.9) → `POST playlists/` |
| Play Crate | Play the previews one after another (local) |
| Edit Tracks / tap a card | Open `/playlists/{id}` |

Missing: member count ("5 members"), likes (128), "+2 tuning" (who is online), "Downloaded for offline" (bonus).

### 5.9 Collaborative Playlist Editor
Route `/playlists/:id` · Figma `1:2`

The user sees: a header card (cover, title, "Curated by", share and settings, members), "Real-time sync active", a pending-sync banner, the ordered track list with drag handles, an activity note, an "Order Conflict Resolved" card, Collaborator Settings, Add Track, and the mini player.

| UI | Call |
|---|---|
| Open | `GET playlists/{id}/`. **Do not use** `GET playlists/{id}/tracks/` — it answers 405 today (G8). |
| Live | WebSocket `/ws/playlists/{id}/` → `PLAYLIST_SYNCED` → replace the list and `version` |
| Drag and drop | `PUT playlists/{id}/reorder/ {track_id: row id, prev_position, next_position, expected_version}`. `prev_position` and `next_position` are the `position` values of the tracks that will be right above and below the moved track (`null` at the ends). `expected_version` is the latest `version` the phone has. |
| After reorder | **200:** save `new_version`. **409:** show the conflict card, reload with `GET playlists/{id}/`, let the user try again. |
| Add Track | Track search (6.7) → `POST playlists/{id}/tracks/` |
| Remove (⋮ menu) | `DELETE playlists/{id}/tracks/{trackRowId}/` |
| Collaborator Settings | Members page (6.10) |
| Settings (gear) | Edit sheet (6.9) → `PATCH playlists/{id}/` (show only to the owner, see G1) |
| Share | System share sheet (no backend) |

Rules:
- If `requires_license` is true and my role is not OWNER or EDITOR, hide drag handles, Add and Remove. The server also says 403. Today the phone cannot know its role (G9), so show the controls and handle the 403 nicely.
- Move the row at once on screen. If the call fails, move it back.
- Fractions in `position` mean moving one track changes only one row.

Missing: "Sara is currently editing" (who is online), "Elena moved this up from #6" (who did what), "Added by Sara" (the API gives only an id — G10), the pending-sync banner (offline bonus), member avatars and count (G9). For the conflict card, use a plain text such as "Someone changed the order at the same time. We loaded the latest order."

### 5.10 Listener Profile
Route `/profile` (tab 4) · Figma `1:1569`

The user sees: avatar, name, handle, "Premium Member", Edit Profile and Privacy Controls, then **3 layers**: Public (bio, stats, genres), Friends-Only (bio, recent rooms, radar switch), Private Vault (devices, delegated control, security email). Then "Curated Vinyl Crates" and "Queue Democracy Rep".

The 3 layers match the subject exactly:

| Layer in Figma | Backend field |
|---|---|
| Public Information | `public_bio` and `music_preferences` (genre chips) |
| Friends-Only Circle | `friends_only_bio` |
| Private Vault | `private_notes` (only the user sees it) |

| UI | Call |
|---|---|
| Load | `GET users/me/` |
| Edit Profile / Privacy Controls | Edit page (6.5) → `PATCH users/me/` |
| Security email "Verify" | Show `is_email_verified` from `auth/me/`. Button: `POST auth/resend-verification/ {email}` |
| Curated Vinyl Crates | My playlists (from `GET playlists/`, `creator == me`) |
| "Rooms Hosted" number | Count events where `creator == me` (from `GET events/`) |
| Gear | Settings (6.11) |
| Share | System share sheet |
| Looking at another person | Same layout, but with `GET users/{id}/`. The server returns only the layers this viewer may see. Add a friend button (6.6). |

Missing: `@handle`, "Premium Member" (subscription is a bonus), followers, "recent rooms attended", the radar switch, the devices list (G14), "Queue Democracy Rep". Hide them.

### 5.11 Delegated Music Control & Devices (optional, service 3)
Route `/devices` · Figma `1:2360`

The user sees: "Active Sound Systems" with Rescan, device cards (Wi-Fi or Bluetooth, who has control, Revoke, Delegate Control), a standby device, and a safety note.

**Backend: Missing completely** (G14). The subject says the license is *per device*, and the user can give control to different friends. A small design that fits:
- `Device` — id, owner, name, platform, model. The app registers itself after login.
- `DeviceDelegation` — device, friend, scope (play/pause, skip, add to queue, full), created, revoked.
- REST: `GET` and `POST devices/`, `DELETE devices/{id}/`, `POST devices/{id}/delegate/ {user_id, scope}`, `DELETE devices/{id}/delegate/{user_id}/`, `GET devices/shared-with-me/`, `POST devices/{id}/command/ {action}`. The server checks the license on every command.
- A WebSocket `/ws/devices/{id}/` so the owner's phone receives the command and really plays or pauses.
- Only accepted friends can be given control.

Do this only after Phase 6. The subject needs 2 of the 3 services, and the backend already has 2.

---

## 6. Extra pages (now drawn in Figma)

The backend or the subject needs these pages. They were first missing in Figma. Figma AI drew them on 2026-10-17 in three sections on Page 1: **Account**, **Profile & Friends**, **Music & Playlists**. The reusable parts are on the page **Music Room — Components**. The *Figma* column gives the node id of each frame (open it with `node-id=17-48555` style links, replace `:` with `-`). Variants are listed after the main frame.

| # | Page | Route | What it has | Calls | Figma |
|---|---|---|---|---|---|
| 6.1 | Register | `/register` | email, display name, password (min 8) | `POST auth/register/` → go to Verify | `17:48555` |
| 6.2 | Login | `/login` | email, password, "Forgot password?" | `POST auth/login/`. On 403 `needs_verification` go to Verify. | `17:48605` (wrong password `17:48649`, not verified `17:48697`) |
| 6.3 | Verify email | `/verify-email` | "We sent an email", a field to paste the token, Resend | `POST auth/verify-email/ {token}` (logs the user in), `POST auth/resend-verification/` | `17:48746` |
| 6.4 | Forgot / Reset password | `/forgot-password`, `/reset-password` | email → then token + new password | `POST auth/forgot-password/`, `POST auth/reset-password/` | Forgot `17:48774` (sent `17:48795`), Reset `17:48821`, Updated `17:48854` |
| 6.5 | Edit profile | `/profile/edit` | display name, avatar URL, 3 labeled text boxes (Everyone / Friends only / Only me), genre chips | `PATCH users/me/` | `17:48887` |
| 6.6 | Friends | `/profile/friends` | tabs: Friends, Requests, Sent, Find people | `GET users/friendships/` (friends = ACCEPTED), `.../received/`, `.../sent/`, `POST .../{id}/accept/` or `reject/`, `GET users/search/?q=`, `POST users/friendships/ {receiver}` | `17:48989` (requests `17:49050`, find people `17:49097`, empty `17:49185`) |
| 6.7 | Track search | `/search-track` (modal) | search box (wait 400 ms after typing), result rows with a preview play button and Add | `GET music/search/?q=`, then add to the event or the playlist | `17:49452` (start `17:49571`, no results `17:49618`, already queued `17:49663`) |
| 6.8 | Invite picker | modal | my friends with check boxes | `POST events/{id}/invite/` or `POST playlists/{id}/members/ {user_id, role}` | Room `17:49787`, Playlist `17:49856` |
| 6.9 | Create / edit playlist | bottom sheet | title, description, "Public" switch, "Only invited people can edit" switch | `POST playlists/` or `PATCH playlists/{id}/` | New `17:49930`, Settings `17:49986` |
| 6.10 | Playlist members | `/playlists/:id/members` | invite a friend as EDITOR or VIEWER. **List and remove are missing (G9).** | `POST playlists/{id}/members/` | `17:50042` |
| 6.11 | Settings | `/settings` | **Server address**, linked accounts (Google: a "Link" button, plus "Linked" (G16 was fixed in 2.4: `linked_providers`); Facebook is not built, D2), change password, log out, app version and device info | `POST auth/social/` **with Bearer** (links the account), `POST auth/change-password/`, `POST auth/logout/ {refresh}` | `17:49316` (change password sheet `17:49383`) |
| 6.12 | Splash | `/` | logo while we check the saved login | `GET auth/me/` | `17:48873` |

Also drawn in Figma (they are variants of pages in part 5): someone else's profile `17:49214` and `17:49266` (see 5.10), "Can't reach server" `17:49434`, and the "Reconnecting" pill `17:53682` (see 4.4, rule 5).

Notes:
- **Verify and reset use a token that the user copies from the email.** The email contains `Token: ...`. The verify link works in a browser on the same computer. The reset link opens a page that only accepts POST, so it shows an error (405). Paste the token in the app instead. The link uses `APP_URL` (`http://localhost:8000` by default), so tapping it on a phone will not work. In development, read the email in Mailhog on the computer.
- Avatar: the backend only stores a URL. Use the picture from Google, or let the user type a URL (G13).
- **Register, the look (made in 1.5).** `mobile/lib/features/auth/register_page.dart`, at `/register` (outside the tabs: no bottom bar). The fields are in the order of Figma: *Display name*, *Email*, *Password* (with the helper *At least 8 characters*); the table above lists them in another order, and Figma wins. The page is built from the shared widgets (top bar without the profile button, 3 `AppTextField`, big `PrimaryButton`, `LabeledDivider`, 2 `SocialButton`). The big button and the Google and Facebook buttons look active but do nothing (1.7 and 1.18 give them their work). *Terms* and *Privacy.* are only text (the plan has no Terms page). *Log in* (cyan) was only text too; since 1.11 it is a link to the Log in page. The back arrow goes to Home until the Welcome page exists (1.17). On 390 × 844 the page fits without scrolling; on a shorter screen, or with the keyboard open, it scrolls. A test (`register_page_test.dart`) checks the place and the size of every box against the numbers of Figma.
- **Register, the checks on the phone (made in 1.6).** Three rules in `mobile/lib/core/validation/field_rules.dart` (plain functions: each gives a short sentence, or `null` when the text is fine). The name must not be empty (only spaces counts as empty, like the backend). The email must look like an email (`something@something.xx`, no space inside; spaces around it are ignored). The password needs at least 8 characters (spaces at the start and the end do not count, because the backend removes them before it counts; an emoji counts as one). They are only quick checks: the backend has the last word, and it alone knows that an email is already used. We tried the rules on the real backend with requests that cannot make a user: it agrees on the name, the password and the shape of the email, except two rare cases (it accepts `maya@localhost`, which the phone refuses; it refuses `maya@studio..cc`, which the phone lets through). The backend also refuses a name longer than 150 characters; the phone does not check that, and the message of the backend shows under the field in 1.7. **When a message shows:** after the user *leaves* a field (the *next* key, or a tap on another field), and from then on it follows the typing, so it goes away as soon as the value is fine. A field the user never visited shows nothing. The password message takes the place of the helper *At least 8 characters*, so the page does not move; a message under the name or the email moves what is below by 24. **The big button is pale (our 40% look, `onPressed: null`) until the 3 values are fine.** Figma draws only the active button, so the page at first differs from the Figma picture in this one place; with 3 good values it is the same again. The messages use the error colors of the theme (`text/error`, a light blue, see 4.3). The page keeps its 3 fields in a small private class `_FormInput` (controller, focus node, rule, *left*); 1.7 adds the errors that come from the backend to it. Tests: `field_rules_test.dart` (the 3 rules) and `register_checks_test.dart` (when a message shows, the layout, the big button).
- **Register, live (made in 1.7).** The big button sends `POST auth/register/` through `AuthRepository.register` (`mobile/lib/data/auth_repository.dart`). The repository turns every failure into an `ApiException`, so the page catches only that. What is sent: the name and the email without spaces, the email in lower case (rule 14 in 4.4), the password as it was typed. The *done* key of the password field sends the form too, when the 3 values are fine. **While the backend works,** the big button shows its spinner, the 3 fields are pale and cannot be used (our choice: Figma has no loading look), and a second tap sends nothing. **A good answer (201)** opens `/verify-email?email=...` with the email *as the backend saved it* (read from the answer). `go` replaces the Register page, so a "back" does not come to a filled form. The Verify page is a placeholder until 1.8. **A 400** puts the message of the backend under the field it names (`email`, `password`, `display_name`), with a capital letter: a used email gives *User with this email already exists.* (the exact text of the real backend). A problem that names no field (`non_field_errors`, no network, a crash of the server, too slow) shows in an *error* banner under the title (the Log in page of Figma puts its banner there: 24 pixels from the title and from the fields), and the page scrolls back to the top, so a user who pressed the big button at the bottom of a short screen sees it. The next try forgets the old problems at once, and a change in a field removes its own message of the backend. **Checked in a real Chrome against the real backend and Mailhog:** a new email gave 201, the Verify placeholder and a message in Mailhog (*Verify your Music Room Account*, with the token); the same email again gave the message under the email field; the backend off gave the *Can't reach the server* banner; Mailhog off gave the *The server has a problem* banner, and the account exists (gap G17). The test users were deleted afterwards. Tests: `auth_repository_test.dart` and `register_live_test.dart`.
- **Verify email, the look (made in 1.8).** `mobile/lib/features/auth/verify_email_page.dart`, at `/verify-email?email=...` (the email comes from the address; without it the copy says *your email*). It is built from the top bar (no profile button), a round badge of 96 with the mail icon (`mail.svg`, from Figma) in cyan, the title *Check your inbox.* (the word *inbox.* in italic cyan), the copy with the email in the Medium weight, an `AppTextField` for the code with its *Paste* action and `autofocus` (so the field has its cyan line, like in Figma), the big button *Verify email*, and the *Resend* block. *Paste* reads the clipboard, cuts the spaces around the text and puts it in the field; a browser that refuses the clipboard is ignored. The back arrow and the link *Use a different email* both lead to Register. The big button and *Resend email* do nothing yet, and *You can resend in 0:30.* does not count down (`formatCountdown` and `resendWaitSeconds` are ready for 1.10). The page scrolls on a short screen. **Checked in a real Chrome against Figma:** the whole picture differs by 1.68 out of 255, every box is at the place of Figma, the colors are the same, and the text is within 2 pixels (the title sits 1 pixel higher, see 4.6). *Paste*, the link and the back arrow were tried in Chrome. Tests: `verify_email_page_test.dart`, and the new groups in `app_text_field_test.dart`.
- **Verify email, live (made in 1.10).** `VerifyEmailPage` is now a `ConsumerStatefulWidget`. `AuthRepository` has `verifyEmail(code)` (`POST auth/verify-email/ {token}`, the code without spaces; the answer `{message, tokens: {refresh, access}, user}` is read by `AuthSession.fromAnswer`) and `resendVerification(email)` (`POST auth/resend-verification/ {email}`, the email through `cleanEmail`). **The big button** is pale until there is a code (spaces do not count), and the *done* key does the same as a tap. While the backend works the button shows its spinner and the code field is pale. **A good code** verifies the email *and* signs the user in (`AuthController.signIn` saves the tokens), then the app opens Home. **A 400** (`Invalid verification token.`, `Verification token has expired.`) shows under the code field; any other problem (no network, a crash of the server) shows in an error banner under the introduction. A banner goes when the user writes in the field, and the next try forgets the old messages at once. A page that the user left before the answer comes ignores the answer (the email is verified; they can log in as usual). **Resend email** is pale for 30 seconds from the moment the page opens (the email was sent a moment ago by Register), and *You can resend in 0:30.* counts down every second. After 30 seconds the link works and the text goes (its place stays empty, so the page does not jump). A tap sends the request, shows a green banner *A new email is on its way.* and starts the 30 seconds again; if the request fails the banner is an error and the user can try again at once. Without `?email=` in the address the link stays pale (there is nothing to send to). The backend deletes the older codes of the user when it sends a new one (read in `ResendVerificationView`), so only the code of the newest email works. **Checked in a real Chrome against the real backend and Mailhog:** register, arrive on Verify (pale big button and Resend, `0:29`), a wrong code (*Invalid verification token.* under the field), the real code from Mailhog with the *Paste* action, Home; the browser storage had the encrypted tokens, and after a reload the app read the saved login back; a second account: *Resend* pale and counting (`0:24` after 5 seconds), working after 30 seconds, then the green banner, the countdown again and 2 emails in Mailhog. The test users were deleted afterwards. Tests: `verify_email_live_test.dart` (24), and new groups in `auth_repository_test.dart`, `auth_session_test.dart` and `auth_controller_test.dart`.
- **Log in, the look (made in 1.11).** `mobile/lib/features/auth/login_page.dart`, at `/login`. The three frames of Figma: the page (`17:48605`), *wrong password* (`17:48649`) and *email not verified* (`17:48697`). Top bar *Log in* (back arrow, no profile button; the arrow goes to Home until the Welcome page exists in 1.17), the title *Welcome back* (*back* in italic cyan), the fields *Email* and *Password* (hints `you@example.com` and `Enter your password`, which are ours: Figma shows typed values), the link *Forgot password?* on the left, the big button *Log in*, `SocialSignIn`, and *New here? Create account* (a link to Register). `LoginPage` has a `problem` parameter (`LoginProblem.wrongPassword` or `notVerified`). *Wrong password* shows an **error banner** *Wrong email or password.* under the title and gives **both fields the error line without a message** (`hasError`). *Not verified* shows a **warning banner** *Your email is not verified yet. Check your inbox.* with the link *Verify now*. To look at them without a backend, a debug or profile build reads `/login?problem=wrong-password` or `/login?problem=not-verified`; the release app ignores it (`kReleaseMode`). In 1.12 the answer of the backend sets the problem. The big button, *Forgot password?* (1.15), *Verify now*, Google and Facebook (1.18) do nothing yet. The word *Log in* at the bottom of Register is a link to this page. **Checked in a real Chrome (a profile web build) against the 3 Figma frames,** with the same values typed (`maya@studio.cc` and 10 characters): the whole pictures differ by 1.19, 1.38 and 1.55 out of 255, every box is at the place of Figma, the colors of the error line and of the banner are identical, and the text is within 2 pixels. *Create account*, *Log in* of Register and the back arrow were tried. Tests: `login_page_test.dart` (the 3 layouts), `text_with_link_test.dart`, `social_sign_in_test.dart`, and a group for `hasError` in `app_text_field_test.dart`.
- **Log in, live (made in 1.12).** `LoginPage` is now a `ConsumerStatefulWidget`. `AuthRepository.login` sends `POST auth/login/` (the email through `cleanEmail`, the password as typed) and reads `{tokens, user}` with `AuthSession.fromAnswer`. `ApiException` has a new kind, **`emailNotVerified`**: a 403 with `needs_verification: true` (the backend sentence talks about Mailhog, so the app says its own: *Your email is not verified yet. Check your inbox.*). `FormInput` (controller, focus node, rule, *left*, `serverError`) moved from the Register page to `lib/features/auth/form_input.dart`, because Register and Log in both use it. **The big button** is pale until the email looks like an email and a password is written (`loginPasswordError`: only *not empty*, because an old account may have another rule and the backend knows if it is right); the messages under the fields show after the user leaves them, like on Register; the *done* key of the password does the same as a tap. While the backend works the button shows its spinner and the fields are pale. **A good login** signs the user in (`AuthController.signIn` saves the tokens) and opens Home. **A 401** shows the error banner *Wrong email or password.* (our sentence, the one of Figma) and gives both fields the error line (`hasError`). **A 403** shows the warning banner, and *Verify now* opens `/verify-email?email=...` with the cleaned email (it does not send a new email: the user has the one from Register, or uses *Resend email* after the 30 seconds). Any other problem (no network, a crash of the server, an answer without tokens) shows an error banner with the sentence of the app. A banner and the error lines go when the user writes again, the next try forgets them at once, and the page scrolls back to the top to show a banner. A page that the user left before the answer comes ignores the answer. The debug address `/login?problem=...` of 1.11 still works (it only sets the banner when the page opens). **Checked in a real Chrome against the real backend:** an account `maya@studio.cc` made unverified through the API; a wrong password gave the error banner and both lines; the right password gave the *not verified* banner and *Verify now* opened Verify with the email; with the backend stopped the banner said *Can't reach the server*; `Alice@42.FR` (capital letters on purpose) logged in as `alice@42.fr` and reached Home, with the tokens encrypted in the browser storage. Because the typed values were the ones of the Figma frames (`maya@studio.cc` and 10 characters), the two banner states could be compared with Figma: 1.38 and 1.55 out of 255, text within 2 pixels, like the look-only pages of 1.11. The test account was deleted. Tests: `login_live_test.dart` (16), a group for `login` in `auth_repository_test.dart`, `loginPasswordError` in `field_rules_test.dart`, and the new kind in `api_exception_test.dart`.
- **Splash, keep me signed in, route guard (made in 1.14).** *What the user sees:* a user with a saved login sees the splash page (Figma `17:48873`) while the app asks `GET auth/me/`, then Home (or the page that the browser asked for). A user with no saved login lands on Welcome at once (no splash: there is nothing to check). *Files:* `lib/features/splash/splash_page.dart`, `lib/features/welcome/welcome_page.dart` (a placeholder until 1.17), `lib/app/router/route_guard.dart`, `lib/data/login_status.dart`, `assets/icons/broadcast.svg`; the call is `AuthRepository.checkLogin()`. *The check* (`loginCheckProvider`, once at the start): no saved login: nothing to do. A saved login: `GET auth/me/` (an old access token is renewed on the way, see 1.13). A **401** that is left after that means the login is dead: sign out (the user lands on Welcome). **Any other problem** (no network, time-out, a crash) **keeps the login** and the user goes on: they may only be offline. `loginStatusProvider` turns the login and the check into `LoginStatus.checking / signedIn / signedOut`. *The router* is now a provider (`routerProvider`, made by `createRouter(ref)`), and `MusicRoomApp` is a `ConsumerWidget`. `redirect` calls `routeGuard` (the rules are in 4.5), and `ref.listen(loginStatusProvider, … router.refresh())` moves the user at once when they log in or out. *The splash look:* the numbers of the Figma frame, all in the middle of 390 × 844: the tile 64 (corners 18), the name 28 (tracking −0.7, a green dot of 7), the tagline Body/14 in `text/soft`, the glow (a circle of 240, 32 pixels above the middle, blur 70 = sigma 35), the bar 120 × 2, 52 pixels above the bottom. Figma draws the bar still, on the left; the app moves it (1.2 seconds per trip, and it stays still on a phone with animations off). **The logo of the Splash frame is drawn wrong in Figma** (see 4.6): the app draws the sign centered, like the Welcome frame does. *The Welcome placeholder:* *Create account* and *Log in with Email* (and, outside the release app, links to Settings and the style guide). The links to Register and Log in that were on the Home page moved here, because a signed-in user cannot open those pages any more. The back arrows of Register and Log in go to Welcome. **Settings stays open to a user who is signed out**: the server address lives there, and a real phone needs it before it can log in. *Checked:* 626 tests (70 new): the rules alone (`route_guard_test.dart`), the check and the status with the rotating fake backend (`login_status_test.dart`), the rules inside the whole app (`route_guard_flows_test.dart`), and the look of the splash against the Figma numbers (`splash_page_test.dart`). `pumpApp` now starts signed in when the address needs a login (Home and the other tabs), and signed out for Log in, Register, Verify email and Settings; a test can say `signedIn: true/false`. 15 deliberate breaks of the new code were all caught (a 16th was a check of the `from` address that could never be true: it was dead code, and was removed). **In a real Chrome with the real backend** (a profile web build): with no login `/` goes to `/welcome` and the backend gets no call; `/home`, `/events`, `/playlists`, `/profile` and an unknown address go to `/welcome`; `/login`, `/register`, `/verify-email` and `/settings` stay. After alice logs in, a reload on `/home` or on `/events` stays there, and the audit log has one `GET /api/auth/me/ 200` (Platform *Web*). A signed-in user who opens `/login`, `/register`, `/welcome`, `/` or `/verify-email` lands on `/home`. With the backend frozen (`docker pause`) the splash stays (`/?from=/events`) and the app goes on with the saved login after about 5.5 seconds (the 5 second connect time-out of Dio). With the server off at the start the login is kept and Home opens. With a temporary hook (not kept in the code) that ruins the saved access token, the audit log shows `GET me 401`, `POST refresh 200`, `GET me 200`, the new tokens are saved and the next reload makes one call (`GET me 200`). With both tokens ruined it shows `GET me 401`, `POST refresh 401`, the tokens are removed from the browser storage and the user lands on Welcome; the next reload makes no call. The splash was compared with the Figma picture: the whole picture differs by 0.86 out of 255, every box is at the place of Figma (the dot and the tagline within 1 pixel), and the name sits 1 pixel higher, like every title (see 4.6). There is no *Log out* button yet (2.2): to test a signed-out start again, clear the site data of the browser.
- **Forgot password (made in 1.15).** `lib/features/auth/forgot_password_page.dart`, at `/forgot-password` (outside the tabs; a page for a user who is not signed in, see 4.5). Two Figma frames: the form (`17:48774`) and the same page after the send (`17:48795`). Top bar *Forgot password* (back arrow to Log in, no profile button), `PageIntroduction` (*Forgot your password?*, with the word *password?* in italic cyan) with the text *Enter your email and we will send you a reset code.*, the field *Email* (hint `you@example.com`), the big button *Send reset code*. 60 pixels under the top bar and 28 between the groups. *What it does:* the big button is pale until the email looks like an email (Figma draws it active; same rule as Log in) and then sends `POST auth/forgot-password/ {email}` (`AuthRepository.forgotPassword`, the email through `cleanEmail`). **The page always says the same thing:** a green banner *If this email exists, a reset code was sent.* above the field, whatever the account (the backend answers 200 for an unknown email too, so nobody can find out who has an account; the page does not even read the answer). After the first send the link *I already have a code* shows under the button (it does nothing until the Reset password page exists, 1.16). The banner goes away when the user changes the email (it talks about the old one); the user can send again. A 400 (the backend does not accept the text, for example `maya@studio..cc`, which the phone accepts) shows the message of the backend under the field; any other problem (no network, a crash) shows an error banner. The field is pale and the button shows a spinner while the backend works, and a second send is ignored. The *Forgot password?* link of Log in opens the page. *Words:* Figma says *reset code*; the email of the backend says *Token* (43 characters) and has a link to `.../api/auth/reset-password/?token=...` that does not work in a browser (that address only takes a POST), so the user copies the token, like for the Verify email page. *Checked:* 660 tests (34 new: `forgot_password_page_test.dart` for the 2 looks, `forgot_password_live_test.dart`, the repository, the shared introduction, the guard and the router); every box of both frames is where Figma puts it. 16 deliberate breaks of the new code were all caught (2 of them first slipped through because two of my tests looked at the fake network too early: fixed). **In a real Chrome with the real backend and Mailhog:** *Forgot password?* on Log in opens the page; `maya` shows *This is not a valid email address.* when the cursor leaves; `maya@studio.cc` (no account) shows the green banner and **no email** arrives in Mailhog; `Alice@42.FR` shows the banner, **one email arrives for alice@42.fr** (*Reset your Music Room Password*, with a token of 43 characters), and the audit log has `POST /api/auth/forgot-password/ 200` (Platform *Web*); `maya@studio..cc` gets the 400 and its message under the field, with no green banner; with the backend stopped the error banner says *Can't reach the server…*; the back arrow goes to Log in; a signed-in user who opens the page lands on `/home`. The pictures were compared with the two Figma frames: the sent state differs by 1.82 out of 255 in the whole picture (every box in place, the texts within 1 pixel, the titles 1 pixel higher as everywhere, see 4.6); the empty form differs only in the big button, which is pale on purpose. The test reset token of alice was deleted from the database after the check.
- **Reset password (made in 1.16).** `lib/features/auth/reset_password_page.dart` at `/reset-password`, and `lib/features/auth/password_updated_page.dart` at `/password-updated`. Both are outside the tabs and are pages for a user who is not signed in (see 4.5). Two Figma frames: *Reset password* (`17:48821`) and *Password updated* (`17:48854`). **Reset password:** top bar *Reset password* (the back arrow goes to Forgot password), the title *A fresh start* (only a title: `PageIntroduction` without text), then three fields 20 pixels apart: *Reset code* (hint *Enter your code*, with the cyan action *Paste*), *New password* (hint *Create a password*, helper *At least 8 characters*, an eye) and *Confirm new password* (hint *Re-enter your password*, an eye), and the big button *Reset password*. 48 pixels under the top bar, 28 pixels under the title and before the button. The big button is pale until the 3 values are fine: a code is written (`resetCodeError`), the password has 8 characters (`passwordError`: spaces at the start and the end do not count, like in the backend) and the second password is the same (`confirmPasswordError`; the message *The passwords do not match.* is ours, see 4.6). *Paste* takes the clipboard with `readClipboardText` and cuts the spaces. A tap sends `POST auth/reset-password/ {token, new_password}` (`AuthRepository.resetPassword`: the code without spaces, the password as typed) and a good answer opens *Password updated* with `context.go`, so the form is not in the history: the back arrow cannot bring back a code that is already used. **The 400 of the backend shows under the field it is about:** `{error: "Invalid reset token."}` and `{error: "Password reset token expired."}` under the code (the backend says *token* where Figma says *code*; Verify email does the same), `{token: [...]}` under the code, `{new_password: [...]}` under the password. Any other problem (no network, a crash) is an error banner under the title. While we wait the fields are pale, the button has a spinner, and a second send is ignored. The messages go away when the user writes again. **Password updated:** a green round badge of 96 with a check mark of 40 (`assets/icons/check_badge.svg`, drawn from the vector of Figma), the title *Password updated* (*updated* in italic cyan, centered), *You can now log in with your new password.*, and the big button *Back to log in*. The back arrow goes to Log in too. The link *I already have a code* of Forgot password now opens the Reset page. *The real backend* (a throwaway account, tried before the code was written): a missing code gives `{token: ["This field is required."]}`, a blank one `{token: ["This field may not be blank."]}`, a short password `{new_password: ["Ensure this field has at least 8 characters."]}` (`1234567 ` too), a wrong code `{error: "Invalid reset token."}`, an old one `{error: "Password reset token expired."}`; a good code with spaces around it still works (the backend cuts them), the same code a second time is refused, and after a good reset the new password logs in and the old one gets 401. *Checked:* 719 tests (59 new: the look of both pages against the Figma numbers, the live behavior of Reset password, the repository, the 2 rules, the clipboard helper, the guard and the router); every box of both frames is where Figma puts it. 22 deliberate breaks of the new code were all caught. **In a real Chrome with the real backend and Mailhog** (a throwaway account, deleted after): Forgot password gives a reset email with a token of 43 characters; *I already have a code* opens the Reset page; a short password and two different passwords show their messages; a wrong code shows *Invalid reset token.* under the code field (the audit log has `POST /api/auth/reset-password/ 400`); with the real code pasted from the clipboard (permission granted to the page) and a new password the page goes to `/password-updated` (`POST ... 200`); the new password logs in (200) and the old one does not (401); the same code a second time shows *Invalid reset token.*; a code made old by hand shows *Password reset token expired.*; with the backend stopped the error banner says *Can't reach the server…*; the back arrow of Reset goes to `/forgot-password`, *Back to log in* to `/login`, and a log in with the new password lands on `/home`. The pictures were compared with the 2 Figma frames: *Password updated* differs by 1.35 out of 255 in the whole picture (the badge by 0.5); the empty Reset form differs by 5.7, almost all of it in the big button, which is pale on purpose (each field differs by 2 or less out of 255). The throwaway account and its tokens were deleted, and alice's password was not touched.
- **Welcome, the look (made in 1.17).** `lib/features/welcome/welcome_page.dart` (the page, the headline and the fine print), `welcome_hero.dart` (the picture card) and `welcome_teaser_card.dart`, at `/welcome`. Figma `1:2487` is **390 × 929.5**, higher than a phone, so the page scrolls. It replaces the placeholder of 1.14. *From top to bottom:* the picture card (350 × 320, corners 16, the big shadow `AppShadows.heroCard`) with the picture (`assets/images/welcome_hero.jpg`, cut in the middle: `BoxFit.cover`), a veil in the color of the page (100% at the bottom, 75% in the middle, 30% at the top), a pill of frosted glass *Brooklyn Sound Node · 12 active* (top left), a pill with 3 round faces that overlap by 8 pixels (top right, `listener_1` to `listener_3`), and the logo (a tile of 40 with the broadcast sign, a green dot with a ring of 2 pixels, the name *Music Room* with a green dot, and *Session Hub v2.4*); the headline *Music sounds better together.* (Plus Jakarta Sans **Bold** 28, tracking −0.7, a line of 35, *together.* in italic cyan) and the text under it (Inter 14, a line of 22.75); the teaser card (350 × 82: a picture of 44 with a cyan veil of 20% in the **overlay** blend mode, *NOW STREAMING NEARBY*, *Late Night Loft Radio*, *Playing • Floating Points*, *8 guests →*); *Create account* (with a music note) and *Log in with Email* (with an envelope); *OR CONNECT WITH* and the Google and Facebook buttons; and the fine print (*By continuing, you agree to our Terms and Privacy Architecture.* with the two names underlined, and a lock with *Decentralized audio session encryption*). *What works:* *Create account* opens Register and *Log in with Email* opens Log in. Google and Facebook do nothing yet (1.18). **The picture, the two pills and the teaser card are pictures, not data**: a user who is not signed in cannot read events (5.1), so the teaser card always shows the room of the design and does nothing when tapped. The underlined words are not links (the plan has no Terms page). Outside the release app two developer links (Settings, style guide) sit under the design. *New things:* the font **Plus Jakarta Sans Bold** (`assets/fonts`, the same release 2.7.1), the folder `assets/images` (the 5 original pictures of Figma, which the app crops in the middle like Figma does), 6 icons (`radio_logo`, `waveform`, `envelope`, `lock`, `arrow_right`, `music_note`: SVGs from Figma), 2 named shadows (`AppShadows.heroCard`, `AppShadows.floating`), and the options on the shared widgets (see 4.7). The numbers of the frame are in the test: the fractions (`24.625`, `20.5`, `32.5`) come from the odd heights of the frame (929.5); Flutter also lays the 2 lines of the text at 46 pixels, like Figma. *Checked:* 761 tests (42 new, `welcome_page_test.dart` and the options of the shared widgets), every box of the frame is where Figma puts it (the buttons of Google and Facebook are 0.5 pixel higher, because the frame has an odd height there). 27 deliberate breaks of the new code were all caught (2 first slipped through: the blur and the transparency of the glass pills were not looked at; fixed). **In a real Chrome** (a profile web build, 390 × 930, the same size as the frame): a start with no login lands on `/welcome` (no call to the backend), *Create account* opens `/register`, *Log in with Email* opens `/login`, the back arrows come back, Google and Facebook do nothing, and the page scrolls to the fine print and the 2 developer links. The picture was compared with the Figma render: the whole picture differs by 3.7 out of 255 (the hero card 1.8, the teaser card 6.5, *Create account* 1.3, *Log in with Email* 1.7), and the texts are within 1 or 2 pixels (the headline is 1 or 2 pixels higher, like every title, see 4.6). *Found while checking:* the veil on the teaser picture must use the overlay blend mode (a plain cyan veil turned the warm photo blue: its average color is now the same as Figma's); the two big buttons of this frame have a raw letter spacing (0.35 and 0.14) that makes their text 6 pixels wider; Flutter's anti-aliasing showed a thin light line around the dark bottom of the picture card when the card had a fill color under the picture, so the card has only the shadow.
- **Social login with the dev token (made in 1.18).** The Google button of **Welcome, Register and Log in** works. (It had a Facebook button next to it, and this note says *the two buttons* below. **Facebook was removed on 2026-10-22, decision D2**: read *Google* everywhere in this note.) `AuthRepository.socialLogin({provider, token})` sends `POST auth/social/` and reads `{tokens, user}` like Log in. The token comes from a `SocialTokenSource` (`lib/data/social_token_source.dart`): `DevSocialTokenSource` gives `dev-google-token:alice@42.fr` or `dev-facebook-token:alice@42.fr` (alice is the user of `make seed`; start the app with `--dart-define=DEV_SOCIAL_EMAIL=bob@42.fr` to sign in as another user), and `NoSocialTokenSource` gives nothing. **The release app never has the dev token** (`createSocialTokenSource(isRelease: kReleaseMode)`): every other build, debug **and profile**, has it, like the other developer helpers of the app (the plan row said *debug build*; a profile build is also only for us, and it lets the Chrome check use a built app). In the release app a tap says *Google sign-in is not available in this version yet.* until the real Google sign-in of 1.20 (Facebook stays unavailable until decision D2). `SocialLogin` (`lib/data/social_login.dart`, `socialLoginProvider`) does the whole action and does not use `ref`, so a closed page cannot break it: it gets the token, calls the backend, and saves the login (`AuthController.signIn`); the result is `signedIn`, `unavailable`, `failed` (with a sentence) or `abandoned` (the page was closed while we waited: **the user is not signed in behind their back**). A token that the backend refuses (400) shows *Could not sign in with Google. Try again.* (our own sentence: the words of the backend are technical); no network and the other problems keep their own sentence. *On the pages:* a tap puts a spinner on that button and makes both buttons ignore taps; on Register and Log in the whole form is pale meanwhile (and the big button does nothing), and a problem shows in the banner under the title (the page scrolls up to it). Welcome has no banner in its design, so it shows a **snack bar** (`AppTheme` has a `snackBarTheme` in the look of a card: ours, the design has none). A good answer opens Home (the guard would send a signed-in user there anyway). `SocialSignIn` got `loading` (the provider whose button has the spinner), and its two actions can be `null` (disabled). *Checked:* 812 tests (51 new: the token source, `SocialLogin`, the repository call, the 3 pages with the same 8 tests each (and 2 more on Register and Log in), the widget and the snack bar theme), 17 deliberate breaks of the new code were all caught (2 first slipped through: the Log in form was empty so its big button was inactive anyway, and the page's own guard against 2 taps in the same frame; the tests now fill the form and tap twice without a frame between). **In a real Chrome with the real backend (`DEBUG=True`):** Welcome > Google gives `POST /api/auth/social/ 200`, the two tokens are saved, Home opens, and after a reload `GET /api/auth/me/ 200` is for **alice@42.fr**; Register > Google and Log in > Facebook do the same; with the backend stopped each page shows *Can't reach the server…* (a snack bar on Welcome, a banner on Register and Log in). The dev social accounts that the backend made for alice (a `SocialAccount` row per provider) were deleted afterwards. *Things to know:* the backend gives a dev token a `provider_user_id` made with Python's `hash()`, which changes each time the backend restarts, so a restart adds one more `SocialAccount` row for the same user (harmless, and only with a dev token). This is gap G7 again: `DEBUG=True` makes `dev-google-token:<any email>` sign in as **that email**; 6.8 closes it.
- **Real Google sign-in (made in 1.20).** With a **Google client ID** the Google button signs in with Google for real; without one nothing changes (the dev token outside the release app, *not available* in the release app). The client ID is read from `--dart-define=GOOGLE_CLIENT_ID=...` (`googleClientId` in `lib/data/google_sign_in_service.dart`); `make mobile-run` gives it from `.env` or from the command line (see 2.3). `GoogleSignInService` is the small door to the plugin (`PluginGoogleSignInService` is the real one, a test gives `FakeGoogleSignInService`): `ready` starts the plugin once (on the web with `clientId`; on a phone with the same web client ID as `serverClientId`, which is what makes Google give an ID token that a server can check), `signIn()` opens the window of Google on a phone and gives the ID token (a user who closes the window throws `SocialSignInCancelled`: **no message, the page only stops its spinner**; the new outcome is `SocialLoginOutcome.cancelled`), and `tokens` is the stream of ID tokens of the web. `GoogleSocialTokenSource` (in `social_token_source.dart`) gives the real token for `google` and the dev token (or nothing) for `facebook`. **The web is different:** Google does not let an app start a sign-in from its own button (`authenticate()` is not supported there), only from a button that Google draws itself. So when `needsRenderedButton` is true, `SocialSignIn(googleWeb: ...)` shows `GoogleWebButton` in the place of our Google button: Google's button (dark, rectangular, *Sign in*, 40 pixels high, as wide as the space; the text language can follow Google's own choice) inside our 48-pixel slot, and every ID token that it gives goes to the page (`SocialLogin.runWithToken`), which signs the user in like a tap would. While anything works (a spinner, or a busy form) our own pale button is shown instead, because Google's button cannot be pale; it comes back when the work ends. Until Google is ready (or when it cannot start) our own button is the fallback, and a tap says *Could not start the sign-in with Google. Try again.* The 3 pages share the same code (`_runSocial`, `_signInWithGoogleToken`, `_googleWeb`). **Good to know:** (1) the plugin loads Google's script when a *web* app starts, even without a client ID (a small request to `accounts.google.com`; the app still works when it fails, tried with that address blocked); (2) the plugin can be started only once, so if it fails to start (no network) a restart of the app is needed; (3) after a Google sign-in the logout of a later step (Profile) must also call `GoogleSignIn.instance.signOut()` so Google forgets the user. **Checked:** 899 tests (80 new: the service on a fake plugin, the token source, `SocialLogin`, the web button, `SocialSignIn`, and 13 tests for each of the 3 pages); 46 deliberate breaks all caught (one was missed at first, the button of Google while a sign-in works, and got its own test). In a real Chrome with a **fake** client ID: Welcome, Register and Log in show Google's button in the left column (Facebook stays ours), it scrolls with the page, and a click opens a window of Google (the answer is Google's own *invalid_client* page, as it must be for a fake ID), so everything up to Google's window works. In the **release app of Android** on the emulator (Android 14 with Google services; plan rule 13, because this step adds a plugin): without a client ID a tap says *Google sign-in is not available in this version yet.*; with a fake client ID the plugin started and asked Android's Credential Manager for a Google account, the emulator has none, and the app said *Could not start the sign-in with Google. Try again.* and kept working. No crash in `adb logcat` in both cases. **Not checked (needs a person):** the real sign-in with a real client ID and a real Google account, in Chrome and on a phone (the Android part also needs the Android client with the SHA-1, the *later* of the plan row). The backend checks the ID token with Google (`tokeninfo`) but not that it was made for **our** client ID (gap G7, planned in 6.8).
- **Settings, the other cards (made in 2.1).** `lib/features/settings/` has `settings_page.dart` (the page: the Server card of 0.8, then the cards, 16 pixels apart, and the *Log out* button), `linked_accounts_card.dart`, `security_card.dart` and `device_card.dart`; the shared `lib/shared/widgets/status_pill.dart` is the Pill of the design (green *Linked*, *Email verified*, *Connected*; 26 pixels high; the Server card uses it too). New icon: `chevron_right.svg`. **Linked accounts** (Figma `17:49340`) has the row of Google only (decision D2): *linked* shows the green pill and the email under the name (126 pixels high for the card), *not linked* shows the small button *Link* like the Facebook row of Figma (108 pixels). The page shows *not linked* for now: the app cannot know yet (gap G16: `auth/me` will list the linked providers in 2.4, and 2.5 reads it and makes *Link* work). Both looks are on `/dev` to compare with Figma. **Security** (`17:49359`): the row *Change password* with the arrow, and the pill *Email verified* (always true: the backend lets nobody in without a verified email). The row is 22 pixels high in Figma; so that a finger can hit it, the part that reacts to a tap is 44 pixels high, and the 11 pixels above and below it are taken from the 16 pixels of space, so the texts stay where Figma has them. **This device** (`17:49367`): three rows (label left, value right, 34 pixels apart) and a note; the values are the **sample values of Figma** (*Android*, *Pixel 8*, *1.0.0*) until 2.2 puts the real ones. **Log out** is the `danger` `SecondaryButton` (350 × 52) with the arrow. All the buttons look active and do nothing yet (*Link* 2.5, *Change password* 2.3, *Log out* 2.2). The Server card is 48 pixels taller than in Figma on purpose (we added the *Use default* and *Save* row; the note of 0.11 said 16). **Checked:** 43 tests of the page and its parts (every card has the heights, positions and sizes of Figma: Linked accounts 108/126, Security 140, This device 214, the pill 26 and 75/115 wide), 25 deliberate breaks all caught (two slipped through at first: the *linked* and *not linked* swap needed a test of its own, and the right-aligned value was only tested through its box, so the test now measures the text itself). In a real Chrome, the cards against the Figma picture: Security **1.4 / 255**, This device **2.4**, Log out button **1.3**, the *Google linked* card of `/dev` **1.8**, the top bar 3.4 (the text of Flutter in a browser is a little bolder than in Figma, the same for every text of the app: measured with 6 texts). *Link* is 1 pixel narrower than the Figma button (the width of its text).
- **Settings, device info and log out (made in 2.2).** *This device* now shows what the app really sends: `settings_page.dart` reads `ref.watch(clientInfoProvider).headers` (the cleaned values, as the backend gets them: *Web*, *Chrome on Linux x86_64*, *0.1.0*), so the card and the audit log always say the same. **Log out** is `lib/data/log_out.dart` (`LogOut` and `logOutProvider`; like `SocialLogin` it holds no `ref`, so a page that is closed while it waits cannot break it). In this order: (1) `POST auth/logout/` with the refresh token (`AuthRepository.logout`; the interceptor adds the Bearer). If the access token was too old, the interceptor renews the login on the way, and the backend blocks the refresh token that we sent (it blocks the old one when it makes a new one), so the call is repeated once with the new refresh token. A `400` (the refresh token was already dead) or a `401` (the whole login was dead) also counts as *done*; any other problem (no network, a 500) gives `LogOutResult.onlyHere`. (2) Google forgets the account (`GoogleSignInService.signOut()`, at most 3 seconds; a problem there is only written to the log). (3) The login is cleared on the phone **always**, even when (1) failed: a user who pressed *Log out* must not stay logged in because of a bad network. Then the page goes to Welcome itself (Settings is open to everybody, so the route guard does not move a signed-out user away from it). Only for `onlyHere` a snack bar says *Logged out on this phone only: the server could not be told.*, because the old refresh token still works on the server for up to 7 days. The button shows a spinner and ignores a second tap. New small parts: `AuthController.session` (reads the login without a new state) and `GoogleSignInService.signOut()`. **Checked:** 950 tests (29 new, 15 of them for `LogOut` itself), 24 deliberate breaks, all caught (one slipped through at first: two swapped rows of the *This device* card; the test now looks at where each row is). In a real Chrome against the real backend (24 checks): the card says *Web* / *Chrome on Linux x86_64* / *0.1.0*, the same as the audit log; *Log out* opens Welcome, the black list grows by one (7 → 8), the old refresh token gives `401 Token is blacklisted`, `/home` sends to Welcome, and the saved login is gone from the browser storage. With the backend container stopped, *Log out* still opens Welcome and the snack bar shows; nothing is blocked (8 → 8) and that refresh token still works (200), which is why the snack bar must tell the user. **Not tried:** the sign-out of a real Google account (it needs the client ID of 1.20).
- **Change password (made in 2.3).** The row *Change password* of the Security card opens the sheet of Figma `17:49383` (`lib/features/settings/change_password_sheet.dart`, `showChangePasswordSheet`; the frame is the shared `AppBottomSheet`, see 4.7). Three password fields (the *Current password*, the *New password* with the helper *At least 8 characters*, and *Confirm new password*; each has the eye) and the button *Update password*, pale until the 3 values are fine: the current one is written (new rule `currentPasswordError`: *Write your current password.*), the new one has 8 characters and the second one is the same (the rules of Reset password). A field shows its message only after the user has left it. A tap (or *done* on the keyboard) sends `POST auth/change-password/ {old_password, new_password}` (`AuthRepository.changePassword`; the interceptor adds the Bearer; the passwords go as typed). **Good answer:** the sheet closes with `true`, the Settings page says *Password updated.* in a snack bar, and the user stays logged in (the same tokens: nothing is renewed or cancelled). **Wrong current password:** the backend answers `400 {"error": "Incorrect current password."}`; the message shows under the first field, the sheet stays with everything the user typed, and writing in a field clears it. A refused field (`{"new_password": [...]}` or `{"old_password": [...]}`) shows under its own field. Any other problem (no network, a crash, a dead login: *Please log in again.*) shows in an error banner between the fields and the button. While the app waits: spinner, pale fields, a second tap sends nothing, and the arrow, the dimmed page and the back button do nothing (a swipe down can still close the sheet; the answer is then dropped). The profile button of the top bar opens the Profile tab. **Checked:** 1013 tests (63 new), 65 deliberate breaks all caught (4 slipped through at first: the second password was sent instead of the first (the test used equal values), a banner of another kind, a field that showed its message when the user came in (not when they left), and `Navigator.pop()` before the profile button's `go` (go_router removes the sheet by itself, so the line was removed)). In a real Chrome against the real backend (25 checks): the sheet against the Figma picture **2.1 / 255** above the button, **1.0** for the active button, **4.3** for the top bar (the known 1 pixel title offset and the heavier Flutter text); a wrong current password shows its message and changes nothing; the right one closes the sheet with *Password updated.*, the login is kept, the old password then gives `401`, the new one logs in on the backend and on the phone; alice's password was put back afterwards. **Found while checking (gap G19):** the backend does not cancel the other logins when the password changes (see part 7).
- **`linked_providers` in `auth/me/` (made in 2.4, [BACKEND], gap G16).** `UserSummarySerializer` (`backend/apps/authentication/serializers.py`) has a new field `linked_providers`: the social accounts of the user, **every provider once, in alphabetical order**, for example `["google"]` (`[]` for a user who has none; `["facebook", "google"]` if both). It reads `user.social_accounts` (one more query). The serializer is the one of every answer that carries the user, so the field is also in the answers of **register, verify-email, login, social and me**. The one that matters next is `POST auth/social/` **with a Bearer token** (the link of 2.5): its answer already holds the new list, so the phone does not need another `GET auth/me/`. No migration. 10 new backend tests (`apps/authentication/test_linked_providers.py`: no account, google, two Google and a Facebook listed as two names, the accounts of another user, the other fields still there, `me` still needs a login, the answer of a link, a first sign-in with Google, the answer of login, one query), 45 backend tests in all, **8 deliberate breaks all caught** (one was a flaky mutant at first: a reversed set can be in the right order by chance; it is now a sure wrong order). On the real backend (14 checks): alice has `[]`, the dev token links Google (`POST auth/social/` with her Bearer: 200 *Google account linked successfully.*), the answer, `GET auth/me/` and the next login say `["google"]`, a second link says *already linked* and changes nothing, bob does not see her account, and `me` without a login is still 401; the Social Account rows of the check were deleted afterwards. **For 2.5:** the list has only the names. The backend does not keep the email of the Google account (`SocialAccount` has `provider` and `provider_user_id` only), so the *Linked* card cannot show the Google email that Figma draws under the name. 2.5 decides: show the email of the user (it is the same one for a person who signed in with Google), or no email line.
- **Profile, top part (made in 2.6, look).** The Profile tab shows the top of Figma `1:1569` (`lib/features/profile/`): `profile_page.dart` puts together the header (`AppHeader`, *Profile*, the small photo), a row with the **gear** (a round button of 40 that opens Settings: it replaces the temporary *Settings* text button, and it is the only way in), the persona card (`profile_persona_card.dart`: the big photo with its ring and green check in `profile_avatar.dart`, the name, *Edit Profile* and *Privacy Controls*, and the soft glow in the top right corner), the title *PRIVACY ARCHITECTURE / Information Access Layers*, and the *Public Information* card (`public_information_card.dart`: the globe, the title, the pill *Public*, the bio in a dark box, *Signature Genre Palette* and the chips). The page scrolls under the header, and keeps room at the end for the bottom bar. **Hidden because the backend has nothing for it** (plan 5.10): the *Share* button (comes with the share plugin of 3.6), the pill *Brooklyn Node Active*, the cast icon, the handle and *Joined Brooklyn Sound Collective*, *Premium Member*, and the three numbers (*Rooms Hosted*, *Shared Crates*, *Followers*). The items that were hidden are not left as holes: the buttons come up under the name (the card is 222 high, Figma 274) and the public card is 249.75 high (Figma 307.75). **Sample data:** the name, the bio, the 4 genres and 2 pictures are the sample of Figma (`profile_sample.dart`, `assets/images/profile_sample*.jpg`), the same for every user, until 2.8 loads `GET users/me/`; then these files go away. *Edit Profile* and *Privacy Controls* look active and do nothing until 2.9. **A finding that only a phone test could make:** on Android an `IconButton` is at least 48 pixels wide (Material), so the gear became a circle of 48 and pushed the whole page down by 8; Chrome (web) does not do that. The button now has `tapTargetSize: shrinkWrap` (40, like Figma), and a test runs it as an Android phone. **Checked:** 1085 tests (72 new), 96 deliberate breaks, all caught (4 slipped through at first and got a test each: the color of the grey square of the card title, the cyan of the small label, the photo of the card (the small one could replace the big one), and the width of the title block). In a real Chrome against the Figma frame: the texts and buttons are at the places of Figma within **0.2 pixel** (14 boxes measured: the header, the check, the name, the title, the card and its text, the chips); the mean difference of the pictures is 1.5 to 2.1 / 255 for the header, the gear and the top of the card, and 4 to 8 for the text-heavy parts (the text of Flutter in a browser is a little bolder than in Figma, like in 2.1; the two halves of the buttons are wider than the Figma ones, see 4.6).
- **Profile, the two other layers (made in 2.7, look).** Under the *Public Information* card the page has the *Friends-Only Circle* card (`friends_only_card.dart`: a deep green icon square with two people, the title, *Shared with confirmed mutual connections*, the green pill *Friends Only*, and the text of the layer, `friends_only_bio`) and the *Private Vault* card (`private_vault_card.dart`: a light cyan square with a vault, the title, the pill *Private · Only you*, the private notes, `private_notes`, and the row *Account Security Email* with the email as `m***@studio.cc` and the green pill *Verified*). The three cards now share one frame, `profile_layer_card.dart` (`ProfileLayerCard`: the dark card with 16 inside and 8 between the parts, the title row, `LayerPill`, and `ProfileTextBox`, the dark box of a text); `PublicInformationCard` was moved onto it. What Figma draws and the app does not (no backend data): the recent rooms and *Live Synced*, the radar switch, the connected sound systems and *3 Devices Online*, the link *Manage Delegated Control & Master Handoff*, and the button *Verify* (see 4.6). The cards are 16 apart. The sample texts (`ProfileSample`) stay until 2.8. **Checked:** 1117 tests (32 new), 53 deliberate breaks, all caught (one slipped through at first: the color of the small mail icon). In a real Chrome against the Figma frame (24 checks): inside each card the title, the small line, the pill and the labels are at the places of Figma within 1.5 pixel; the title rows differ from the Figma pictures by 5.9 / 255 (friends) and 10 (private: its small line says another thing), the email row by 8.7 (text weight, and the pill that replaces the button). **Found while checking:** `make up` rebuilt the backend image and took the newest libraries (see C7 in part 7); the 45 backend tests still pass.
- **Profile, live (made in 2.8).** The Profile tab shows the profile of the user who is logged in. New parts: `lib/data/my_profile.dart` (`MyProfile`: id, email, display name, picture address, the 3 texts and the genres; `MyProfile.fromAnswer` is careful: a `null` text is an empty text, a value of the wrong type is ignored, a list of genres keeps only the names, and an answer with no `id` or no `email` is not a profile), `lib/data/profile_repository.dart` (`ProfileRepository.fetchMine()` = `GET users/me/`; a failure is an `ApiException`, like the account calls), `lib/data/my_profile_controller.dart` (`myProfileProvider`, an `AsyncNotifier`: *loading*, *data* or *error*, and `reload()` for *Try again*), and `lib/core/format/mask_email.dart` (`alice@42.fr` becomes `a***@42.fr`). The page (`profile_page.dart`, now a `ConsumerWidget`) draws the 3 cases: a **spinner** while the call runs, an **error banner** with the sentence of the app and the link *Try again* when it fails (no network, a crash, a dead login), and the cards when it works. The round button with the gear stays in the 3 cases, because a wrong server address is fixed in Settings. The profile loads the first time that the tab is opened, stays in memory (changing tabs does not call the backend), and loads again when **who is logged in changes** (a log out and a log in as another user: the first profile is never shown to the second user; a renewed token does not count) or when the **server address** changes. The picture is `NetworkImage(avatar_url)` in the header and in the card; with no address, or a picture that cannot be loaded (`errorBuilder`), `AppAvatar` shows the person icon. The sample data of 2.6 and 2.7 (`ProfileSample`, the two sample pictures) is removed. **A finding about Riverpod 3:** a provider that fails is built again by itself, up to 10 times with longer and longer waits (200 ms, 400 ms, 800 ms...). For this page that means a spinner for about half a minute with the backend off, and extra calls: `myProfileProvider` has `retry: (retryCount, error) => null` (new rule 15 in 4.4). The test helper `FakeAuthBackend` now answers `GET users/me/` (`sampleProfile()`), so the three tests of the token that used `users/me/` as a neutral protected call use the path `things/`. **Checked:** 1170 tests (53 new), 46 deliberate breaks, all caught (one slipped through at first: the cyan color of the spinner). In a real Chrome against the real backend (30 checks): alice's own name, bio, notes, genres and `a***@42.fr`; the backend stopped (`docker stop musicroom_backend`) shows the error with *Try again* and no card, *Try again* with the backend still off shows the error again, with the backend back it loads her profile, and bob sees only his own profile; the audit log shows `GET /api/users/me/ 200` from `Web | Chrome on Linux x86_64`.
- **Edit profile, the look (made in 2.9).** The page `/profile/edit` (`lib/features/profile/edit_profile_page.dart`; outside the tabs, so no bottom bar; only for a user who is signed in) draws Figma `17:48887`. Both buttons of the Profile tab, *Edit Profile* and *Privacy Controls*, open it (`context.go`: the 3 privacy layers are on this page), and the arrow of its top bar goes back to the Profile tab. New files: `edit_profile_page.dart` (it reads `myProfileProvider`, so it asks the backend again only when the profile is not there, for example after a reload of the page on this address: the top bar without *Save* and a cyan spinner, or the error banner with *Try again*, like the Profile tab), `edit_profile_form.dart` (the form), `edit_layer_card.dart` (the frame of the 3 cards: 350 wide, 16 inside, the icon of 20, the pill, the title, the parts 16 apart) and `genre_editor.dart` (*Music taste*: the genres as chips with an "x", *+ Add genre*, *Suggestions*). From the top: the top bar with *Save* (`TopBarTextAction`), the photo in a ring of 104, *Avatar link* (hint `https://…`), *Display name*, the locked *Email* (a lock and *You cannot change your email.*), *PRIVACY ARCHITECTURE / Information access layers*, the card *Public information* (a text area *Public bio* with the counter `103 / 300`, then the genres), the card *Friends-only circle* (a text area and *Only your accepted friends can read this.*), the card *Private vault* (a text area and *Nobody else can ever see this.*), and the bar *Save changes*, 92 high at the bottom (the page scrolls between the top bar and this bar; the `SafeArea` of the page keeps the home line of a phone free). The fields start with what the user has now (the profile of the tab). **The look only:** both *Save* buttons and *+ Add genre* look active and do nothing, and the chips do not react (the widgets already take the callbacks `onRemove`, `onAdd` and `onAddNew`; 2.10 gives them). **Found while building:** (1) a genre with a very long name made the pill overflow: the text of `StatusPill` now ends with `…`; (2) the dashed line of *+ Add genre* had one dash that was twice as long where its two ends met: the pattern now fits a whole number of dashes (84 dashes of 4.02); (3) *+ Add genre* looked pale (40%) because it had no action: the form gives it an empty one for now, so it looks like Figma; (4) a test that starts the app twice in one test keeps the address of the first start (the two buttons have one test each). **Checked:** 1290 tests (120 new), 191 deliberate breaks: 175 were caught at once and 16 slipped through; 3 of these turned out to change nothing (a `readOnly` that the text field already sets itself, an `opaque` that the round chip already has, and a home line that the `SafeArea` already adds), so the code lost those lines, and the other 13 got a test; the second run of those 13 and their neighbors (32 breaks) caught all. In a real Chrome against the real backend (73 checks), after `PATCH users/me/` gave alice the data of the Figma sample (her own data was put back at the end, and checked): *Save changes* (20, 1740, 350, 52), *+ Add genre* (36, 956, 318, 38) and *Save* are at the places of Figma, the whole page without the photo differs by **2.3 of 255** from the Figma picture (the parts: 0 to 1.4 for the plain ones, 1.4 to 5.9 with texts, 7.2 for the thin block of the two titles: the text of Flutter in a browser is a little bolder than in Figma, like in 2.6), the dashes have the period (8), the color and the thickness of Figma, typing in the bio changes the counter, the locked email takes no typing, the two *Save* buttons send nothing (the audit log shows no `PATCH` from the app), and in a window of 844 high the form scrolls while the top bar and *Save changes* stay in place.
- **Edit profile, live (made in 2.10).** Both *Save* buttons (the top one and *Save changes*) do the same thing (`lib/features/profile/edit_profile_form.dart`). **1. They check** the two fields that have a rule (`field_rules.dart`: `displayNameError`, written and 150 characters at most; `avatarLinkError`, empty is fine, or a web address that starts with `http://` or `https://`, 200 characters at most, no space inside): a field that is wrong shows its message and gets the cursor. **2. They send only what changed** (`ProfileRepository.updateMine` = `PATCH users/me/`; the keys are `display_name`, `avatar_url`, `public_bio`, `friends_only_bio`, `private_notes` and `music_preferences`): the texts without the spaces around them, a picture address that was emptied as `null`, and the email never (the field is locked, and the backend ignores it anyway). A user who changed nothing just goes back to the Profile tab; a field that was changed and put back as it was is not a change. **3. The answer:** `MyProfileController.save(changes)` keeps the profile that the backend answers (it is the whole profile), so the Profile tab shows the change at once with no second `GET`. A refusal (400) gives the message of each field (`{"avatar_url": ["Enter a valid URL."]}` goes under *Avatar link*), and any other problem (no network, a crash, a message about a field that the form has not) shows in the error banner above the big button. A dead login (401 and a renewal that is refused) sends the user to Welcome, like on the other pages. A good save shows the snack bar *Profile saved.* and opens the Profile tab. **The genres are live:** a tap on a chip removes it, a tap on a suggestion adds it at the end, and *+ Add genre* opens `AddGenreSheet` (see 4.6 and 4.7). **What the real backend does** (tried on 2026-10-23 with alice; her data was put back): `PATCH` takes any of the 6 fields alone and answers the whole profile; `email`, `id` and `date_joined` are ignored (still a 200); a blank or null name is refused, and so are 151 characters; the name is saved without the spaces around it; a picture address can be `""` or `null`, is refused when it is not a URL or has more than 200 characters, and `ftp://` passes; the 3 texts take `null`, `""` and 10,000 characters; `music_preferences` is refused only when it is `null` (a string, numbers and an object are accepted: gap G20); `PUT` needs the name. **A real bug, found by a test and older than this phase:** after a log out and a log in as another user, an answer that came late (a *Try again* or a save that the first user had started) could replace the profile of the second user, because `ref.mounted` is still true when a provider is built again. The controller now counts its builds and a call drops its answer when the number moved (rule 16 of 4.4; it fixes `reload()` of 2.8 too). **Also:** `displayNameError` now refuses more than 150 characters, and the Register page uses it too. **Checked:** 1383 tests (93 new), 111 deliberate breaks: 105 were caught at once and 6 slipped through (two taps in the same instant, the cursor that goes to the wrong field, the banner and the backend messages of the last try that stayed during the next try, the kind of the banner, and the banner that stayed when a genre was removed); each got a test, and the second run of those 6 and their neighbors (22 breaks) caught all. In a real Chrome against the real backend (45 checks; the script failed once in 3 runs, at a step where the headless Chrome did not take the typing of the name, and passed again at the next run: no problem of the app was found): alice changes her bio and the Profile shows it at once (one `PATCH users/me/ 200` and no second `GET`; nothing else of her profile changes), an empty name and a bad link show their message and send nothing, the real backend refuses `https://example` (*Enter a valid URL.*) and its message is under the field, the genres (remove one, add a suggestion, add *Trip Hop* in the sheet, and the sheet refuses `house` when she has *House*) are saved in that order, the email cannot be typed, with the backend stopped (`docker stop musicroom_backend`) the banner is above the big button and a second *Save* after `docker start` works, and the arrow sends nothing; alice has her own data back at the end (checked).
- **Friends, the look (made in 2.11).** The page `/profile/friends` (`lib/features/friends/friends_page.dart`; outside the tabs, no bottom bar; only for a user who is signed in) draws Figma `17:48989` and its empty state `17:49185`: the top bar (*Friends*, the arrow and the profile button, both go to the Profile tab), then in `FriendsView` the tabs *Friends 12 / Requests 2 / Sent / Find people* (the first one is open; the others do nothing yet), the search box (*Search friends*, with the magnifier), and the rows of the friends (`PersonRow`, 12 apart); with no friend the search box and the rows give way to the empty state *No friends yet* and the button *Find people* (56 under the tabs). The page shows the 5 sample friends of Figma (`friends_sample.dart`, the person icon in place of the photos) until 2.12 loads the real ones; in a build that is not the release app, `/profile/friends?empty=true` shows the empty state (like `?problem=` of the Log in page). The way in is the new row *Friends* of the *Friends-Only Circle* card (see 4.6). **Checked:** 1451 tests (68 new), 92 deliberate breaks: 86 were caught at once and 6 slipped through (the gap before the arrow, the requests number, the padding and the screen reader flag of the row *Friends*, the hash of `Person`, and a flag `container` of `PersonRow`, which changed nothing, so it was removed); the other 5 got a test and were caught. In a real Chrome against the Figma frames (54 checks): the tabs, the search box and the 5 rows are at the places of Figma to the pixel (`B5`: 20, 202 + 88 n, 350, 76), the whole page without the avatars differs by **0.77 of 255** from Figma (the rows 0.6 to 1.0, the search box 2.1, the tabs 3.7, the top bar 2.7), the empty state is at the places of Figma (the big button at 20, 410, 350, 52; the badge 0.3; the page without the first tab 1.2), the title *No friends yet* is the known 1 pixel higher, and the text of the sentence is a little bolder (7.7, the usual 4 to 8 of 2.6); the row *Friends* of the Profile opens the page and the arrow comes back.
- **Friends, live (made in 2.12).** The page loads the friends of the user (`lib/data/friendship.dart`: `Friendship.fromAnswer(row, myId:)` says which side of a row is the other person and keeps the status; `friends_repository.dart`: `GET users/friendships/`; `friends_controller.dart`: `friendsProvider`, with the accepted ones in the order of the names, the case ignored). **The real answer** (read on 2026-10-23): a plain list, no pages, all the statuses (the seed has Alice to Bob, `ACCEPTED`), each row has `id`, `sender`, `sender_name`, `sender_avatar`, `receiver`, `receiver_name`, `receiver_avatar`, `status`, `created_at`; the other person is `sender` or `receiver` depending on my id, which the controller takes from the profile (`myProfileProvider.selectAsync`). The page (`friends_page.dart`, now a `ConsumerWidget`; the sample friends and `?empty=true` of 2.11 are removed) shows a cyan spinner (*Loading your friends*), the error banner with *Try again* (it loads the profile first if that failed too), or `FriendsView`. The tab says *Friends N* (the number of friends, not of the rows that the search shows) and *Requests* with no number until 2.13. The search box filters by name as the user types (any case, spaces around do not count). Same safety rules as the profile: `_builds` for a late answer (rule 16), `retry: null` (rule 15), loads again on a new server address and on a new login, not on a renewed token and not when the profile is saved. **A bug that only the real Chrome found:** with the backend off the page said *Something went wrong* instead of *Can't reach the server*, because Riverpod 3 wraps the problem of a provider that another one waits for (new rule 17 in 4.4); a test now checks the sentence. The rows and the button *Find people* of the empty state still do nothing (2.13 to 2.16). **Checked:** 1505 tests (54 new), 52 deliberate breaks: 48 were caught at once (two of them looked not caught only because my script took the word *loading* of a test name for a load error), 3 slipped through and got a test (a row with no id on my side, the side that sent the request in the equality, the centered line of the search with no result), and 1 changed nothing (a watch of the log in state that the profile already gives), so it was removed. In a real Chrome against the real backend (22 checks): alice sees *Bob Dylan* (one `GET users/friendships/ 200`, the row at 20, 202, 350, 76, the tab *Friends 1*), bob sees *Alice Wonder*, the search finds *DYL* and says that nobody is *zzz*, with the backend stopped the page says *Can't reach the server...* and *Try again* brings the friends back, and with the friendship put to `REJECTED` alice gets the empty state and *Friends 0* (put back to `ACCEPTED` at the end, checked).
- **Friends, the tabs Requests and Sent (made in 2.13).** The page has 3 working tabs (*Find people* is in the next note, made in 2.15). **One call is enough:** `GET users/friendships/` already has the requests that wait (`PENDING`, the user is the `receiver`), the requests that the user sent (`PENDING`, the user is the `sender`) and the friends (`ACCEPTED`), each with `created_at`; so the controller keeps all the rows (`FriendsData`) and the 3 lists are made from them, with no call to `received/` or `sent/` (they give the same). *Accept* and *Reject* call `POST users/friendships/{id}/accept/` and `.../reject/` (`FriendsRepository.answerRequest`; the answer of *accept* has the row, the answer of *reject* has only a message, so the app changes the status itself): the person moves to *Friends* at once, with no second `GET`, and the tab numbers follow (*Friends 3*, *Requests* with no number). A late answer after a log out is dropped (rule 16). The real backend (tried with test users that were deleted at the end): the 403 sentence for the sender is *Only the recipient can accept a friend request.* **Checked:** 1581 tests (76 new), 86 deliberate breaks: 81 were caught at once, 2 slipped through and got a test (a row with no date that sorts first, a late answer that could not change anything in the second user's data), and 3 changed nothing and were left out (a null check that the compiler already forces, a flag `container` of the card, and the guard of the tab *Find people*, which has no effect until 2.15). In a real Chrome against the real backend and the Figma frame `17:49050` (28 checks): with *Elena Rostova* and *Marcus* asking alice 2 hours ago the 2 cards are at 20, 184 and 20, 320 (350 x 124), the picture under the tabs without the avatars differs by **0.9 of 255** from Figma (the cards 2.7 to 2.8, the line of the number 7.1: the usual bolder text), *Accept* gives one `ACCEPTED` row in the database and *Reject* one `REJECTED`, the tab *Friends* then lists Bob and the new friend, and the tab *Sent* shows *Dave Check* with *Sent 3d ago*.
- **[BACKEND] Friend request tampering, G2 (made in 2.14).** Changed only `backend/apps/users/views.py` (one line, with a comment) and `backend/apps/users/test_users.py` (3 tests). Before the fix, on the real backend, alice (the sender) wrote `PATCH users/friendships/{id}/ {"status": "ACCEPTED"}` and got a 200 and an accepted friendship with nobody's consent; `PUT` did the same. Now both give `405 Method "PATCH" not allowed`, for the sender and for the receiver, and the status stays `PENDING`; `accept` by the receiver and `reject` still work, `accept` by the sender is still 403, a user who is not in the request gets 404 for `GET`, `accept` and `DELETE`, and a `POST` that carries `status: ACCEPTED` makes a `PENDING` request (the view writes the status itself). `DELETE` (to end a friendship) is left open for the two people of the row. The app never used `PUT` or `PATCH` on friendships. **Checked:** `make test`: 48 tests pass (45 before); the new test fails without the fix; the probe on the real backend (a test user, deleted at the end) answers 405 and leaves the status `PENDING`.
- **Friends, Find people (made in 2.15).** The tab *Find people* (Figma `17:49097`) has the search box (the magnifier on the left and, while there is some text, a small *x* on the right) and a card for each person that the backend finds (`PersonCard`: picture, name, one line of the public bio, the first 2 genres as small chips, and on the right a button or a pill; 120 high with a button, 114 with a pill). **The search:** `GET users/search/?q=<text>` (`PeopleRepository.search`). The backend looks at the display name **and the email**, answers at most 20 people, never the user who asks, and nobody for an empty text. `UserProfile.fromAnswer` reads each row (name, picture, public bio, genres; a row with no `id` is left out). The search starts when the user stops typing for 400 ms (or presses the search key), the spaces around the text are cut, an empty box searches nothing, and an answer of an older search is dropped (a counter, rule 16 of 4.4). **The right side of a card comes from the friendships that the page already has** (`FriendsData.relationTo(personId)`, no extra call): no row → *Add friend*; the user sent a request and it waits **or was refused** → the pill *Request sent* with a clock (the sender is not told about a refusal, as in *Sent*); the person asked the user → *Accept* (the same call as in *Requests*); accepted → the green pill *Friends*. *Add friend* calls `POST users/friendships/ {receiver: id}` (`FriendsController.sendRequest`): the answer is the new row, which goes into the data at once, so the card says *Request sent*, the tab *Sent* has the person, and nothing is loaded again. The button is pale while the call runs, and a late answer after a log out is dropped (rule 16). **Tried on the real backend (2026-10-24):** `POST users/friendships/` with a person who does not exist is `400 {"receiver": ["Invalid pk ... - object does not exist."]}`, with no receiver `400 {"receiver": ["This field is required."]}`, and **a second request to the same person is a 500 with a page of HTML** (`IntegrityError`): this is the new gap **G21**. The app never sends it, because a person with a row never has *Add friend*. **Checked:** 1691 tests (110 new), 103 deliberate breaks: 99 were caught at once, 3 slipped through and got a test fixed or added (a very long name that could use 2 lines, and 2 tests of a late answer and a late problem that looked at the screen one redraw too early), and 1 changed nothing that a user can see and was taken out of the code (a counter that the screen never read). In a real Chrome against the real backend and the Figma frame `17:49097` (44 checks): with 4 test users made like the 4 people of Figma (*Julian K.*, *Sara Chen* with a request from the viewer, *Devon Vance* a friend, *Elena Rostova*) the 4 cards are at y 202, 334, 460 and 586 (350 wide; 120, 114, 114, 120 high), the button *Add friend* is 85 x 32, and the page without the avatars, the tabs and the text of the box differs by **1.49 of 255** from Figma (the cards 2.5 to 4.0, the top bar 2.7, the magnifier 1.3, the x 0.1: the usual bolder text). A new user searched *bob* and tapped *Add friend*: the card said *Request sent*, the database had `Nina Newbie -> Bob Dylan PENDING`, there was one `POST` that answered 201, the tab *Sent* showed Bob, and Bob saw *Requests 1* with her card and the button *Accept* on her card in his search, and the pill *Friends* on the card of Alice. With the backend off the tab shows the error with *Try again*, and *Try again* finds the person.
- Friendship has no "unfriend" button in the design. `DELETE users/friendships/{id}/` exists if you need it.

---

## 7. Backend problems and decisions

Found by reading the code (not by running it). **A** is security and privacy. The subject says an authenticated user must not reach other users' data, so fix these before the demo.

> **Where each fix lives (part 8):** C1 was fixed in 0.1. C2 is half fixed in 0.1 (`.DS_Store`), and `backend/player.html` waits for your decision. C3 was not changed in 0.4: it needs your OK. C4 is in 6.10. C5 needs no fix, because the app asks you to paste the code. G6 was fixed in 1.19. G16 was fixed in 2.4. G2 is in 2.14. G3 is in 4.1. G5 is in 4.2. G8, G9 and G10 are in 5.1, 5.2 and 5.3. G1 is in 5.17. G4 is in 6.7. G7 and C6 are in 6.8. G14 is in 7.1 and 7.2. G19 (found in 2.3) is not planned: it waits for your decision.

### A. Security and privacy

| ID | Problem | Fix |
|---|---|---|
| G1 | Anyone who can *see* a public event or playlist can also edit or delete it (`PUT`, `PATCH`, `DELETE`). There is no owner check in `events/views.py` and `playlists/views.py`. | Only the creator may update or delete. |
| G2 | A user can accept their *own* friend request with `PATCH users/friendships/{id}/ {"status":"ACCEPTED"}`, then read the other person's friends-only text. | Make `status` and `receiver` read-only on update, and block PUT/PATCH. Keep `accept` and `reject` only. **Fixed in 2.14:** `FriendshipViewSet` has `http_method_names = ['get', 'post', 'delete', 'head', 'options']`, so `PUT` and `PATCH` answer 405 for everybody (tried on the real backend before and after: before, the sender's `PATCH` answered 200 and the status became `ACCEPTED`). *Accept* and *reject* stay the only ways to answer, and only the receiver can use them (403 for the sender). 3 backend tests (48 in all) cover the sender, the receiver, a stranger (404) and a `POST` that writes `status: ACCEPTED` (it is `PENDING` anyway); the first one fails without the fix (`200 != 405`). |
| G3 | The WebSockets do not check login or permissions. Anyone with an event or playlist id can listen, even to private ones. | Add a small JWT check (`?token=<access>` in the address) and the same visibility rules as REST. The app will connect that way. |
| G4 | `GET logs/` returns the last 100 log rows of **all users**, including IP addresses. | Return only my rows, or admin only. |
| G5 | Suggesting a track to a **private** event does not check that the user can see the event (only voting does). | Use the same visibility check in `SuggestTrackView`. |
| G6 | No rate limit on login, register, or forgot password, so brute force is possible. The subject asks for protection. | Add DRF throttling on the auth endpoints. **Fixed in 1.19:** `5/min` for login and register, `3/min` for forgot-password and resend-verification, counted in Redis; see the rule in 3.1. |
| G7 | `DEBUG` is `True` by default, and then the token `dev-google-token:<any email>` logs in **as that email**. (With the real Google sign-in of 1.20 the second half also becomes real: a Google ID token made for *another* app is accepted too.) The Google ID token is not checked against our own client ID (`aud`). The Facebook token is not checked against our app either (nothing in the app uses it, D2). | `DEBUG=False` everywhere except local dev, a real `SECRET_KEY`, `ALLOWED_HOSTS`, closed CORS. Check `aud` and the Facebook app. |
| G19 | Changing the password (`POST auth/change-password/`, and `reset-password` too: read in the code, not tried) does **not cancel any login**: every refresh token made before keeps working. Tried on the real backend in 2.3: login A, login B, change the password with B, then `POST auth/refresh/` with the refresh token of A still answers **200**. So a stolen login survives a password change (and a person who changes their password because a phone was lost does not lock that phone out). Also `change-password` has **no rate limit**: someone with a valid access token can try current passwords without limit (the 4 limited calls of G6 do not include it). | After a good change, blacklist all the `OutstandingToken` rows of the user (except the refresh token of the phone that changed it, if you want that phone to stay logged in), and add `throttle_scope` to `ChangePasswordView`. **Not done: your decision** (the app works as it is). |
| G20 | `PATCH users/me/` (tried on 2026-10-23) checks almost nothing. `music_preferences` takes a string, numbers, an object, or 100 items of 500 characters (only `null` is refused); `avatar_url` takes `ftp://...`; `public_bio`, `friends_only_bio` and `private_notes` take 10,000 characters. Someone with the API can fill a profile with big or strange data, and the public profile of a user goes to every stranger. | Make `music_preferences` a list of at most 20 texts of at most 30 characters, make the picture address `http` / `https` only, and give the 3 texts a maximum (for example 300 for the public bio, like the design). The app already cleans what it reads, sends only good data, and stops the public bio at 300 characters. **Not done: your decision.** |

### B. Missing or broken features the design needs

| ID | Problem | Fix |
|---|---|---|
| G8 | `GET playlists/{id}/tracks/` answers **405**. A POST-only route with the same address is listed first in `playlists/urls.py`. (Code read. No test covers it.) | Add a `get` method, or remove the duplicate. For now use `GET playlists/{id}/`. |
| G9 | Playlist members: you can only add. There is no list, remove, or change role. The playlist data has no `my_role` and no `members_count`. | Add `GET` members, `DELETE members/{user_id}/`, and `my_role` and `members_count` in the serializer. This unlocks "Shared With You", "5 members", and hiding edit buttons. |
| G10 | Event tracks and playlist tracks give `added_by` as an id only. | Add `added_by_name`. |
| G11 | An event has **no "now playing"**: no current track, start time, or next. Phones cannot agree on what is on air. | Add `current_track` and `current_started_at`, a host-only `POST events/{id}/next/`, and a WebSocket message `NOW_PLAYING`. Skip votes are optional. |
| G12 | Event list has no status (live, soon, ended), listener count, cover, genre, server search or filters. Invitations have no accept or decline. | Add only what the UI really uses. |
| G13 | No avatar upload (only `avatar_url`). | Later. Use the social picture. |
| G14 | The delegation service does not exist. | See 5.11. |
| G15 | Bonus items (paid plan, offline sync, iBeacon, web) have nothing in the backend. | Only after the mandatory part is perfect. |
| G16 | `GET auth/me/` does not say which social accounts are linked, so Settings cannot show "Linked". The friend calls also have no bio, only name and picture. | Add `linked_providers` to `auth/me/`. For friends, show name and picture only. **Fixed in 2.4 for `auth/me/`** (the friends part is only a rule for the app: name and picture). |
| G17 | `POST auth/register/` makes the user and *then* sends the verification email, with no transaction. If the mail server is down (for example Mailhog is off), the call answers **500** but the account already exists, so the next try says *already exists*. (Found in 1.6 by a test request, not by reading; `RegisterView` in `apps/authentication/views.py`.) | Catch the mail error and still answer 201 (the user can press *Resend*), or wrap both steps in `transaction.atomic()` so a failed email undoes the account. The app shows a plain message for a 500 either way. |
| G18 | The email is not compared in lower case. The serializer checks that an email is free letter by letter, but `create_user` then writes the domain in lower case. So `Alice@42.fr` or `ALICE@42.fr` are accepted as **new accounts** next to `alice@42.fr`, and `alice@42.FR` crashes with a **500** (`IntegrityError`, the lower-cased email already exists). Log in is letter by letter too, so a user who registered as `Maya@studio.cc` cannot log in with `maya@studio.cc`. (Found in 1.7 with requests that cannot make a user; `RegisterSerializer`, `User.objects.create_user`.) | Write every email in lower case (`validate_email` in the serializers, and the `create_user` call), and add a unique check on `Lower(email)`. The app already sends lower case (rule 14 in 4.4), so it does not make the mistake. |
| G21 | **A friend request can be made twice, and the second one crashes the backend.** `POST users/friendships/` for a person who already has a request from the user is a **500 with a page of HTML** (`IntegrityError`: the model has `unique_together (sender, receiver)`, but the view does not check it). And the other direction is not checked at all: tried on 2026-10-24, `bob` sent a request to `alice`, who was already his friend, and got a **201**, so the pair had two rows (the test row was deleted at once). With two rows a person can be a friend and *waiting* in the same lists. (Found in 2.15.) | In `perform_create`, look for a row between the two users in **either** direction (any status except a refusal of the other person's request, if you want to allow a new try) and answer a clean 400 (*A friend request already exists.*); add a backend test. The app is safe without it (it never sends a second request), but another client could. **Not done: waits for your OK, it is a backend change that was not in the plan.** |

### C. Cleanup

| ID | Problem | Fix |
|---|---|---|
| C1 | **Fixed (mini phase 0.1).** There was no `.gitignore`, no `.env.example` and no `.env`. The subject fails the project if keys are public. | Now there is a root `.gitignore`, a `.env.example` (committed) and your own `.env` (ignored by git). |
| C2 | **Half fixed (mini phase 0.1).** The two `.DS_Store` files are removed from git (staged, they leave the repo with your next commit). `backend/player.html` is still tracked, and `/player/` still serves the old web player. | Your decision: keep the player for debugging on purpose, or remove it. |
| C3 | The `Makefile` has macOS Docker paths. `fclean` and `re` prune **all** Docker data. | Keep the fallback to `which docker`. Warn people, or make prune project-only. |
| C4 | No CI. | See 2.7. |
| C5 | Email links use `APP_URL` and the reset link does not work in a browser. | See the notes in part 6. |
| C6 | `docker-compose.yml` has the database password (`musicroom_password`) written in plain text. `settings.py` has a default `SECRET_KEY` text and the same default database password. The subject says every key and password must live only in `.env`, so a strict reader may call these public credentials. The demo passwords in `seed_data.py` are in git too. | Read them from `.env` (in compose: `${DB_PASSWORD}`), and stop the backend when `SECRET_KEY` is missing and `DEBUG=False`. Be ready to explain that the seed passwords are only for the demo. This changes backend files, so it needs your OK. Planned inside 6.8. |
| C7 | `backend/requirements.txt` has no pinned versions (`>=`). When the Docker cache is gone, `make up` builds the image again and installs the newest libraries. This happened on 2026-10-23 (Django 5.1.15, Django REST framework 3.17.2, redis 8.1.0, requests 2.34.2): the 45 backend tests still pass, but a rebuild on another day can break the backend. | Pin the versions (the `pip freeze` of an image that works) before the demo. **Not done: your decision.** |

### Decisions the team must take

| ID | Question | My suggestion |
|---|---|---|
| D1 | **Who plays the music in a live room?** (a) Only the host's phone plays and the others are remote controls. This needs G11. (b) Every phone plays the top track's 30-second preview alone, not in sync. | Start with **(b)**. It needs no backend change and the vote flow is what the subject grades. Move to (a) later with G11. |
| D2 | Google only, or Google and Facebook? | **Decided on 2026-10-22 (by you): Google only.** There is no Facebook app or Facebook sign-in behind the button, so the Facebook buttons were removed from the app (Figma still draws them). The backend code for Facebook stays, and nothing uses it. The subject says Facebook *or* Google, so Google alone is enough. |
| D3 | Do we build the third service (delegation)? | Not now. The subject needs 2 of 3 and the backend already has 2. |

---

## 8. Mini phases (the build order)

The big **Phases 0–7** stay. But we do not build a whole Phase in one go. Each Phase is cut into **mini phases**: one page, or less than one page. After every mini phase we stop, you check it, and only then we go on.

### 8.1 How we work (the rules)

1. **Small.** One mini phase = one small thing you can see or test: one page, or a part of a page. If it grows bigger than about one hour, we cut it in two (for example `4.9a` and `4.9b`).
2. **Each page is built in layers.** First the **look** (the screen from Figma, with fake data). Then **live** (the real backend calls). Then the **edge cases** (loading, empty, error). Long pages get one mini phase per layer. Short pages share one.
3. **The loop for every mini phase:**
   1. I tell you in 3 lines what I will build.
   2. I build **only that**.
   3. I run `flutter analyze` and `flutter test`. For a screen I show it next to the Figma picture.
   4. I tick the box in this file, write the next step, add a section for this mini phase to `mini-phases-darija.md` (what was added and what was fixed, in Darija with Latin letters), and make **one git commit** for this mini phase.
   5. **I stop** and wait for you. Nothing else changes in the meantime.
4. **You stay in charge.** You can always say:
   - `go 0.1` — build that mini phase.
   - `explain` — I explain the new code in 5 to 10 simple lines.
   - `change` or `split 4.9` — we change the step or make it smaller, in this file first.
   - `next` — go on.
5. **Small shopping list.** A package, a widget, an icon or a picture is added in the first mini phase that needs it, not before. For a *look* step I read the Figma frame first. The icons and pictures are saved in `assets/` in that step (the Figma download links die after 7 days).
6. **No surprises.** I ask before I install something big (for example the Android SDK: I said about 3 GB, and with Java, Gradle and the virtual phone it was about 17 GB in the end) or delete something. I make one git commit after every mini phase, on `main`, and I never push unless you ask.
7. **Green before the next step.** `flutter analyze` has no errors and `flutter test` passes (for a **[BACKEND]** step: `make test`). Logic gets a test. A screen gets a side-by-side picture with Figma.
8. **Backend steps** are marked **[BACKEND]**. They change the Django code, they are small, and each one has a test. If a teammate owns the backend, you can send them the text of the step.
9. **Chrome first.** The early steps run in Chrome, inside a phone-wide column (390 px, like Figma). The Android emulator has been ready since 0.10 (`make mobile-emulator`); we use it for the steps where the phone matters (Phase 4, GPS). To test two people at the same time, use a normal window and a private (incognito) window.
10. **The plan can change.** If a step is too big or wrong, we fix this file first. Then we build.

### 8.2 Where we are (2026-10-20)

- **Backend:** switched off on 2026-10-18 at your request: the backend and Mailhog are stopped (Postgres and Redis still run). `make up` starts everything again, and we need it in 0.9. The `.env` file was made in mini phase 0.1.
- **Flutter:** 3.47.7 is installed in `~/develop/flutter`. It is not in the shell PATH (`export PATH="$HOME/develop/flutter/bin:$PATH"`). Chrome is ready, and so is the **Android emulator** (0.10, see 2.5). To see the app live in Chrome: open a terminal in the repo root and run `make mobile-run`. Chrome opens at `http://localhost:5000`. While it runs, save a file and press `r` (reload in about a second), `R` (restart) or `q` (stop). Close it with `q` when you finish, so no server stays on. **When a step adds a new package (the `pubspec.yaml` changes), stop it with `q` and start `make mobile-run` again.** `r` and `R` are not enough for a package with native code (a *plugin*, like `shared_preferences`): the app then stops with `MissingPluginException`. The other shortcuts are `make mobile-deps`, `make mobile-test` and `make mobile-analyze` (made in 0.4). To see it in the phone: `make mobile-run-phone` (it starts the phone, waits for it, and runs the app in it; the same as `make mobile-emulator` and then `make mobile-run DEVICE=emulator-5554`; made in 0.10 and changed on 2026-10-22). Close the phone by closing its window.
- **`mobile/`:** the Flutter project exists (made in 0.3). The app opens on the Home tab with the bottom bar (Home, Events, Playlists, Profile; Home, Events and Playlists are empty, and Profile has its look since 2.6 and 2.7 and shows the real profile since 2.8). The style guide (text styles and colors) is at the address `/dev`, and the Home page has a link to it (only outside the release app). The Profile tab has a round button with a gear (since 2.6; before, a *Settings* text button) that opens `/settings` with the Server card: the address field, *Test connection* with its pill (made in 0.9), *Use default* and *Save* (made in 0.8). Every call of the app carries the 3 headers (see 2.6). The errors of the backend are read in one place, `ApiException` (made in 1.1, see 3.5). The shared widgets exist (see 4.7): the 3 buttons and the "OR CONNECT WITH" line (1.2), the text field `AppTextField` (1.3), and the top bar and the banner (1.4). The Settings page uses them (buttons, text field, and the real top bar with the profile button). The Register page exists at `/register` (the look in 1.5, the checks on the phone in 1.6, and the call to the backend in 1.7, see the notes in part 6): a new account opens `/verify-email?email=...`, which is a placeholder until 1.8. The first backend call of the account is in `mobile/lib/data/auth_repository.dart` (`AuthRepository`). The Verify email page has its look since 1.8 and works since 1.10 (see the notes in part 6). The Log in page has its look since 1.11 and works since 1.12 (`/login`; in a debug build `/login?problem=wrong-password` or `?problem=not-verified` shows its two banners; the Home page has a link to it). The saved login exists since 1.9 (`TokenStore` and `AuthController`, see 4.2): `main()` reads it at the start, and since 1.10 the Verify email page signs the user in with it. Since 1.13 every call of `dioProvider` carries the token and renews it (see 4.2). Since 1.14 the app opens on a splash page, and a route guard decides which pages a user may open (see 4.5): a user with no login lands on Welcome (a placeholder until 1.17), and a saved login is checked with `GET auth/me/` at the start. The Welcome page has its look since 1.17 (the real page of Figma: picture card, headline, teaser card, buttons), and the Google button of Welcome, Register and Log in signs in with the dev token since 1.18 (outside the release app; the Facebook button next to it was removed on 2026-10-22, D2). Since 1.20 they sign in with **Google for real** when the app has a Google client ID (`GOOGLE_CLIENT_ID` in `.env`, see 5.1): a phone opens the window of Google, and Chrome shows the button that Google draws. Without a client ID nothing changed. Since 1.19 the backend limits Log in, Register, Forgot password and Resend email (gap G6, see 3.1), and the app says *Too many tries. Wait a minute.* for the 429 on all four pages. The Forgot password page has its look and works since 1.15 (`/forgot-password`), and Reset password and Password updated since 1.16 (`/reset-password`, `/password-updated`): the whole way back into an account that you forgot the password of works with the real backend. The **release app of Android was checked in the emulator** (a temporary check, not kept in the code: the real storage wrote, read and cleared a value, and *Test connection* gave *Connected*). The **browser was checked in 1.10** (the first step that writes the login): the two tokens are saved encrypted in the `localStorage` of the site (`FlutterSecureStorage.access_token`, `FlutterSecureStorage.refresh_token`, and the key `FlutterSecureStorage`; no readable token in them), and after a reload of the page the saved login is read back. Outside the release app the Home page has a link to Register. Android and iOS package name: `com.musicroom.app`. Dart package name: `app`. The name that people see is `Music Room` (changed in 0.11). Platforms: Android, iOS and web. The first big Phase 0 was stopped and rolled back on purpose, and we build it again in small steps.
- **Figma:** ready (41 frames; colors and fonts as in 4.3).
- **Git:** all the work is on `main`, one commit per mini phase (the commit message starts with the mini phase number). The branch `flutter-app` was merged into `main` and deleted on 2026-10-19 at your request. Nothing is pushed to GitHub yet. 0.2 has no commit (it changed no file), and 0.3 and 0.5 are in one commit (their files grew together).
- **Done so far:** 46 of 110 mini phases (0.1 to 0.11, 1.1 to 1.21, 2.1 to 2.4 and 2.6 to 2.15). **2.5 (link Google) is skipped for now:** the Google sign-in is not enabled in the backend yet (your message of 2026-10-22). **Phase 0 and Phase 1 are finished** (the report of the Phase 1 check is in part 8, under the Phase 1 table; the only open part is your real Google sign-in). Phase 2 has started.
- **Next mini phase: 2.16** (Someone else's profile, look and live: Figma `17:49214` and `17:49266`; `GET users/{id}/`; a stranger sees the public information and a lock card, a friend also reads the friends-only text). **2.5 waits** for the Google sign-in in the backend: it needs the real link (`POST auth/social/` with the Bearer; the card reads `linked_providers`; decide what it shows under the name, see the note of 2.4).
- **Waiting for you (1.20):** the real Google sign-in needs a Google client ID, and only you can make it (the steps are in 5.1: a Google Cloud project, the consent screen with your Google account as a test user, and a *Web application* OAuth client with the origins `http://localhost:5000` and `http://localhost`). Write `GOOGLE_CLIENT_ID=...` in `.env`, run `make up` and `make mobile-run`, and press the Google button of Welcome in Chrome. Tell me what you see; I could not try this part (it needs a real client ID and a real Google account). Then press *Settings > Log out* and the Google button again: Google must ask which account to use (the Google sign-out of 2.2; I could not try it either). Android needs a second client (package `com.musicroom.app` and the SHA-1) and comes later.
- The open decision D4 (should the release app refuse plain `http://`?) is still waiting for your answer. It does not stop the work, but Register and Log in both send a password: over `http://` it travels in clear text. I did not change the release behavior without your OK.

### 8.3 The map

| Phase | What we build | Mini phases | What you can show at the end |
|---|---|---|---|
| 0 Ground | Repo, backend check, Flutter project, colors, fonts, router, server address, API client | 11 | The app starts, looks dark and teal, and talks to the backend |
| 1 Account | Welcome, Register, Verify, Log in, Forgot, Reset, Splash, Google | 21 | Register, get the email, verify, log in, stay signed in |
| 2 Profile and friends | Settings, Profile, Edit profile, Friends, Find people, Other profile | 17 | Friends-only text is visible only after the friend accepts |
| 3 Music and player | Track search, preview player, mini player, Now Playing | 7 | Search a song and play a preview from any page |
| 4 Events (service 1) | Events list, Create Room, Live room (vote, WebSocket), Invite | 20 | Two accounts vote and see the same new order at once |
| 5 Playlists (service 2) | Library, Editor (drag, versions, WebSocket), Members | 18 | Two devices drag at the same time and end with the same order |
| 6 Home, safety, polish | Home, states, security fixes, load test, CI, README | 12 | The whole mandatory part works with no known bug |
| 7 Optional | Delegation (service 3), bonuses | 4 | Only if Phase 6 is perfect (the subject says so) |

How to read the tables below: **Done** is the box we tick. **Figma · Backend** says which frame and which calls the step uses (the details are in sections 3, 5 and 6). **Check** is what you can do yourself to see that it works.

### Phase 0 — Ground (tools and project, no real page yet)

| Done | ID | Mini phase (what we build) | Figma · Backend | Check |
|---|---|---|---|---|
| [x] | 0.1 | **Repo hygiene and `.env`.** A root `.gitignore`, a `.env.example` and a real `.env` (never committed). Stop tracking the two `.DS_Store` files. | Gap C1, and C2 for the `.DS_Store` files. `docker-compose.yml` reads `.env`. | `make up` works again (it said `.env not found`). `git status` never shows `.env`. |
| [x] | 0.2 | **Backend smoke check** (no code). Run `make seed`, open Swagger and Mailhog, log in as alice with `curl`. *You learn what the 4 containers do.* | Swagger `localhost:8000/api/docs/`. Mailhog `localhost:8025`. `POST auth/login/` | Swagger opens. Mailhog opens. The `curl` login prints `{"tokens": …}`. |
| [x] | 0.3 | **Flutter project "hello".** Remove the empty `mobile/` folders, run `flutter create`, replace the demo with a centered "Music Room" text inside a phone-wide column. Decide the Android package name (Google sign-in needs it later). *You learn: widget, `main()`, hot reload.* | `~/develop/flutter` | `flutter run -d chrome` shows the text. `flutter analyze` and `flutter test` are green. |
| [x] | 0.4 | **Makefile targets** `mobile-deps`, `mobile-run`, `mobile-test`, `mobile-analyze`. The subject wants the dependencies to install with one command. | Root `Makefile`. Gap C3 (only if you agree). | From the repo root: `make mobile-deps && make mobile-test` works. |
| [x] | 0.5 | **Colors.** `AppColors` from the Figma color variables (table in 4.3) and a dark theme. A dev-only page `/dev` shows every color. *You learn: `ThemeData`.* | Figma variables "Music Room — Colors" | On `/dev` each of the 27 colors has the same name and value as in Figma. (The helper variables like `…/opacity-30` are not copied: we use `withValues(alpha: …)`.) |
| [x] | 0.6 | **Fonts and text styles.** Inter and Plus Jakarta Sans in `assets/fonts`. About 10 styles in `AppText`, shown on `/dev`. | Figma text styles (4.3) | The text on `/dev` looks like the Figma text (side-by-side picture). |
| [x] | 0.7 | **Router and 4 tabs.** `go_router` with Home, Events, Playlists, Profile (empty pages) and the bottom bar. *You learn: routes.* | Figma bottom bar (inside `1:779`) | Tabs switch the page and the address (`/events`). Each tab keeps its place. Browser Back works. |
| [x] | 0.8 | **Server address setting.** Page `/settings` with only the *Server* card: address field, Save, "Use default". Saved on the device. Default: Chrome `http://localhost:8000`, Android emulator `http://10.0.2.2:8000`. | Figma `17:49316` (Server card). Section 2.5 | Change the address and reload the page: it is still there. "Use default" resets it. A text that is not a URL shows an error. |
| [x] | 0.9 | **API client and the 3 headers.** A Dio client that uses the saved address and sends `X-Client-Platform`, `X-Device-Model`, `X-App-Version` on every call. A "Test connection" button: any answer from the backend, even 401, means *Connected*. It goes in the Server card of the Settings page (the row of Figma with the *Connected* pill). | `GET auth/me/` (401 without a token). CORS already allows our headers. | Backend up: green *Connected*. `docker stop musicroom_backend`: red *Can't reach the server* (then `docker start musicroom_backend`). In `/admin` (the admin from `make seed`) the newest Audit log shows our platform, device and version. |
| [x] | 0.10 | **Android emulator** (optional now). I ask before I install the Android SDK (I said about 3 GB; it was about 17 GB in the end, see 2.5). Plain `http://` is allowed in the *debug* build only. | Section 2.5 | The same app runs in the emulator and *Connected* is green with `10.0.2.2:8000`. |
| [x] | 0.11 | **Phase 0 check.** Run all the checks above again. | | The app starts, looks dark and teal, and can call the backend. |

#### Phase 0 check report (mini phase 0.11, 2026-10-20)

I ran every check of Phase 0 again, for real: the backend, the Makefile, a real Chrome (the web build, read through Flutter's accessibility tree, with real mouse and keyboard events), the Android emulator (debug **and release** app), and the colors, text styles and pictures against Figma, which I read again. Result: **everything of Phase 0 works, and the check found 4 real problems and 1 wrong statement. All 4 problems are fixed and have a test.**

| Phase | What I checked | How | Result |
|---|---|---|---|
| 0.1 | `.env` is ignored and was never committed; `.env.example` has no secret; no `.DS_Store`, key or generated file is tracked; Docker really reads `.env` (random `SECRET_KEY`); `make up` | git, docker | OK |
| 0.2 | `make seed`, Swagger and Mailhog answer 200, login of alice gives `tokens` and `user`, `make test` | curl, make | OK (25 backend tests) |
| 0.3 | Android and iOS id `com.musicroom.app`, package `app`, `pubspec.lock` is in sync, no generated file in git, no `print` or `TODO` | grep, `flutter pub get --enforce-lockfile` | OK |
| 0.4 | `make mobile-deps`, `-test`, `-analyze`; a missing Flutter gives a clear message; every target in a dry run | make | OK |
| 0.5 | The 27 colors: names and values read again from Figma (and the 6 transparent ones: base color and opacity), and read from the real `/dev` page | Figma plugin API, Chrome | OK, all 27 equal |
| 0.6 | The 22 Figma text styles are in 4.3; the 11 `AppText` styles show the same font, weight, size, line height and tracking as Figma | same | OK |
| 0.7 | `/` goes to `/home`; 4 tabs and their addresses; Back goes the same way; a direct link opens the right tab; Settings has no bar; the bottom bar is within 1 px of fresh Figma renders for all 4 tabs | Chrome, pictures | OK |
| 0.8 | Save, reload, Use default, 7 bad addresses (each with its own message) and 2 good ones, in the real localStorage | Chrome | OK |
| 0.9 | Connected; backend stopped gives *Can't reach the server*; started again gives Connected; wrong address; Test connection never saves the address; the audit log row is `Web, Chrome on Linux x86_64, 0.1.0`; the same in `/admin`; the Connection row is within 1 px of Figma | Chrome, docker, database | OK |
| 0.10 | The debug APK has `usesCleartextTraffic` and `debuggable`, the release APK has neither (read inside the APKs); the debug app runs in the emulator, Connected, audit log row `Android` | `aapt2`, emulator | OK |
| 0.10 | **The release app in the emulator** | emulator | **It never started** (see problem 1). Fixed. |

The browser test had 50 checks, all passed, with 0 errors in the browser console. App tests: 124 pass (in random order), `flutter analyze` and `dart format` are clean, 95% of the lines of `lib/` are run by the tests. Both web builds (profile and release) work, and the release web build has no `/dev` page and no link to it.

**Problems found and fixed**

1. **The release app of Android never started (the worst one).** It stayed on the Flutter splash screen. The log said `NoSuchMethodError ... SharedPreferencesApiRegistrar.getAll(..., kotlin/coroutines/Continuation)`. Cause: a release build runs R8, which renames code, and it renamed the Kotlin type `Continuation` to `t4`; the new JNI-based `shared_preferences_android` 2.5 looks the method up by its exact name, so `main()` failed. A debug build has no R8, so the debug app, the tests and Chrome all hid it. Fix: `isMinifyEnabled = false` and `isShrinkResources = false` in `mobile/android/app/build.gradle.kts` (the release app is 3 MB bigger), and a test, `test/android/release_build_test.dart`. Checked again in the emulator: the release app opens Home, Settings and shows Connected, and the audit log row is `Android`. New rule 13 in 4.4 says how to check a release app.
2. **The shadows did not match Figma.** Figma has `0 4 12` (cards) and `0 -4 20` (bottom bar); the code had blur 6 and 10. Figma blurs with sigma = blur ÷ 2, Flutter makes sigma = `0.57735 × blurRadius + 0.5`, so the shadows were about 40% too sharp (I measured Flutter's sigma with a test to be sure). Fix: `AppShadows` (see 4.3).
3. **Colors written outside the theme** (the black sides of the phone column, and the two shadow colors), against our own rule. Fix: they moved into `lib/app/theme`, and the test `theme_rules_test.dart` now fails if a screen writes a color, a `TextStyle`, a font size or a shadow by itself.
4. **The app was called `app`** on the phone (the name under the icon), in the iOS settings and in the browser tab, because `flutter create` uses the project name. It is now `Music Room` everywhere (`android:label`, `CFBundleDisplayName` and `CFBundleName`, the `<title>` and `manifest.json` of the web page), and the test `test/platform_names_test.dart` keeps it.

**A wrong statement of 0.10, now corrected in 2.5:** "plain `http://` is allowed in the debug build only". The manifest is right (checked inside both APKs), but the release app still reaches `http://10.0.2.2:8000` (I tested it), because the Dart HTTP client ignores Android's flag.

**Open points (not bugs of Phase 0)**

- **D4, your decision:** should the release app refuse a plain `http://` server address (only `https://`)? Today it accepts both. My suggestion: yes, but only before we send passwords (Phase 1.x). For development you would still use `http://` in the debug app.
- iOS: no App Transport Security exception yet (plan 2.5), and I cannot build or test iOS on Linux. Needs a Mac.
- The release app is signed with the debug key (the Flutter template). Real signing is a Phase 6 job.
- An unknown address (for example `/nope`) shows the default `go_router` error page with technical text (`GoException: no routes for location`). The design needs a real "Not found" page (3.5), a Phase 6 job.
- The Settings card is 16 px taller than in Figma on purpose: we added the Save and Use default row (Figma has none).
- Harmless warning in a release build: `cupertino_icons` font not found. We use no Cupertino icon.
- No-window emulator mode is not usable on this laptop (see 2.5), so the emulator always opens a window.

### Phase 1 — Account (Welcome, Register, Verify, Log in, Forgot, Reset, Splash)

| Done | ID | Mini phase (what we build) | Figma · Backend | Check |
|---|---|---|---|---|
| [x] | 1.1 | **Error messages** (no screen). One `ApiException` and a parser for `{error}`, `{detail}`, `{field: [messages]}`, no network and time-out. | Section 3.5 | `make mobile-test` shows a passing test for each shape. |
| [x] | 1.2 | **Buttons.** `PrimaryButton`, `SecondaryButton`, `SocialButton` and the "OR CONNECT WITH" line. States: normal, pressed, disabled, loading. Shown on `/dev`. They replace the 2 small private buttons of the Settings page (made in 0.8). | Figma components: Primary `17:50727`, Secondary `17:50782`, Social `17:50835` | `/dev` matches the Figma components. A test: a loading button shows a spinner and ignores taps. |
| [x] | 1.3 | **Text field.** `AppTextField`: label, hint, helper, error, focus line, password eye. It replaces the simple field of the Settings page (made in 0.8). Remember: Flutter adds 4 pixels on each side of the text (`inputGap`), so `contentPadding` is the Figma padding minus 4, and set `visualDensity: VisualDensity.standard`. | Figma Text field `17:51323` | `/dev` shows all the states. Tests: the eye shows and hides the password; an error shows its message. |
| [x] | 1.4 | **Top bar and banner.** `AppTopBar` (back button, small "MUSIC ROOM", title, and the profile button on the right) and `AppBanner` (info, success, warning, error). The top bar replaces the private one of the Settings page (made in 0.8). | Figma Top bar `17:51830`, Banner `17:52580` | `/dev` shows the 4 banner kinds. A long title ends with "…" and is never cut. |
| [x] | 1.5 | **Register — look.** The page. The button does nothing yet. | Figma `17:48555` | Matches the Figma picture at 390 px. |
| [x] | 1.6 | **Register — checks on the phone.** Name needed, email shape, password at least 8 characters. Messages under the fields. The button waits until all is valid. | Section 6.1 | Wrong values show the messages. Tests for the 3 rules. |
| [x] | 1.7 | **Register — live.** Send the form, show loading, go to the Verify page with the email, show backend errors under the field. The Verify page itself is built in 1.8, so for now `/verify-email` is a placeholder page that shows the email. Needs the backend and Mailhog running (`make up`); with Mailhog off the backend answers 500 although the account is made (gap G17). | `POST auth/register/` | A new email gives 201 and the email appears in Mailhog. The same email again shows an error under the email field. |
| [x] | 1.8 | **Verify email — look.** Mail badge, code field with *Paste*, resend text with a timer. | Figma `17:48746` | Matches the Figma picture. |
| [x] | 1.9 | **Saved login** (no screen). `TokenStore` (secure storage) and `AuthController` (signed in or not; sign in; sign out). *You learn: provider and notifier.* | | Tests: sign in saves, sign out clears, a restart reads it back (with a fake storage). |
| [x] | 1.10 | **Verify — live.** Send the code, you are signed in and go to Home. Resend with a 30 s wait. | `POST auth/verify-email/`, `POST auth/resend-verification/` | Paste the code from the Mailhog email: you land on Home. A wrong code shows an error. |
| [x] | 1.11 | **Log in — look.** The page and its 2 banners (wrong password; not verified). The word *Log in* at the bottom of Register (made in 1.5, now only text) becomes a link to this page. | Figma `17:48605`, `17:48649`, `17:48697` | The 3 pictures match Figma. |
| [x] | 1.12 | **Log in — live.** Success: Home. 401: the banner "Wrong email or password." and both fields in error. 403 `needs_verification`: the *not verified* banner; *Verify now* opens Verify with the email. | `POST auth/login/` | `alice@42.fr` logs in. A wrong password shows the banner. A new unverified account shows the other banner. |
| [x] | 1.13 | **Token on every call, and refresh.** Add `Authorization: Bearer` (never on public calls). On 401 do **one** `POST auth/refresh/`, save the *new* refresh token, repeat the call. If refresh fails, sign out. *You learn: interceptor.* | `POST auth/refresh/` (it rotates the token) | Tests with a fake server: 5 calls fail together and only 1 refresh happens. The new refresh token is saved. A bad refresh signs out. |
| [x] | 1.14 | **Splash, keep me signed in, route guard.** Read the saved login, call `GET auth/me/`, go to Home or Welcome. Signed-out people cannot open the tabs. | Figma `17:48873`. `GET auth/me/` | Log in and reload the page: still signed in. Clear the site data in Chrome (DevTools, Application) and reload: you land on Welcome. |
| [x] | 1.15 | **Forgot password** (look and live). It always shows the *sent* banner. | Figma `17:48774`, `17:48795`. `POST auth/forgot-password/` | Send alice's email: the reset email is in Mailhog. |
| [x] | 1.16 | **Reset password** (look and live) and the *Password updated* page. | Figma `17:48821`, `17:48854`. `POST auth/reset-password/` | Use the code from Mailhog: *Password updated*. Log in with the new password works; the old one fails. |
| [x] | 1.17 | **Welcome — look and links.** Hero picture, teaser card, buttons. *Create account* opens Register, *Log in with Email* opens Log in. It replaces the placeholder of 1.14 (`WelcomePage`). The back arrows of Register and Log in already come here since 1.14, and the links to Register and Log in left the Home page in 1.14; the placeholder's debug links to Settings and the style guide stay in debug builds. | Figma `1:2487` | Matches Figma. Google and Facebook do nothing yet. |
| [x] | 1.18 | **Social login with the dev token** (debug build only). Google sends `dev-google-token:alice@42.fr` (Facebook did too until it was dropped, D2). The buttons of Register (made in 1.5) and of Welcome both do this. Works while the backend has `DEBUG=True`. | `POST auth/social/` | Tap Google in a debug build: you are signed in as that user. |
| [x] | 1.19 | **[BACKEND] Too many tries (G6).** Limit login, register and forgot-password (and resend-verification, which sends an email too). The app shows "Too many tries. Wait a minute." for 429. | Gap G6 | After a few wrong logins in a row the backend answers 429 and the app shows the message. A backend test. |
| [x] | 1.20 | **Real Google sign-in.** Set up Google Cloud together (web client first, Android SHA-1 later). `google_sign_in` gives an ID token and we send it. Facebook was dropped (D2). (Built and tested; **the real sign-in waits for your client ID**: the steps are in 5.1.) | `POST auth/social/`. Decision D2. Android package name `com.musicroom.app` (chosen in 0.3) | You sign in with your own Google account in Chrome. |
| [x] | 1.21 | **Phase 1 check.** (The report is under this table.) | | A new account gets its email in Mailhog, is verified and is signed in. A restart keeps the session. Google (or the dev token) works. |

#### Phase 1 check report (mini phase 1.21, 2026-10-22)

I ran the whole account journey again, for real: a real Chrome (the web build of 1.20, read through Flutter's accessibility tree, with real mouse and keyboard events) against the real backend and the real Mailhog, the **release app** and the **debug app** in the Android emulator (typing on the virtual keyboard with `adb`), and all the tests. Result: **everything of Phase 1 works, and the check found no new bug in the app.** It found one problem in the way you start the phone (fixed, see below).

| Phase | What I checked | How | Result |
|---|---|---|---|
| 1.1 | `ApiException` for every shape of answer; the 429 of 1.19 | 41 tests, the real answer of the backend | OK |
| 1.2, 1.3, 1.4 | The shared widgets are on every page (buttons, field, top bar, banner) | tests, Chrome, the phone | OK |
| 1.5, 1.6, 1.7 Register | A new account (`phase1-chrome@musicroom.test`) opens `/verify-email?email=...`; the backend answers 201 and the account is **not** verified yet | Chrome, and again on the phone (`phase1-phone@...`) | OK |
| 1.8, 1.10 Verify | The email is in Mailhog (*Verify your Music Room Account*, a code of 43 characters); the code verifies the email and **signs the user in** (Home); the backend answers 200 | Mailhog API, Chrome, phone (typed on the virtual keyboard) | OK |
| 1.9 Saved login | A reload, and closing and opening Chrome again, keep the session. On the phone, stopping the app and opening it again goes straight to Home (`GET auth/me/` 200 as `alice@42.fr`, read from the Android secure storage) | Chrome, phone | OK |
| 1.11, 1.12 Log in | The right password gives Home (Chrome, phone); a wrong one gives the banner *Wrong email or password.* (401) | Chrome, phone | OK |
| 1.13 Token on every call and refresh | Not repeated live (an access token lives 60 minutes). The real refresh was checked in 1.14; the tests of the interceptor (33 in 1.13) use a fake backend that rotates the refresh token like the real one | tests | OK (by tests) |
| 1.14 Splash and route guard | No login: `/` opens Welcome and `/home` goes to Welcome. Signed in: `/login` goes to Home | Chrome | OK |
| 1.15, 1.16 Forgot and Reset | *If this email exists, a reset code was sent.*; the email *Reset your Music Room Password* is in Mailhog; the code opens *Password updated*; the NEW password logs in, the OLD one gets 401; the same code a second time gets 400 *Invalid reset token.* | Chrome, Mailhog, API | OK |
| 1.17 Welcome | **3.71 / 255** away from Figma (3.73 in 1.17): no change after 1.18, 1.19 and 1.20 | picture comparison | OK |
| 1.18 Dev token | Welcome, Google: Home, in Chrome and on the phone (debug app); the backend answers `POST auth/social/` 200, `Android`. The release app says *not available* | Chrome, phone | OK |
| 1.19 Too many tries | 5 wrong logins say *Wrong email or password.* (401), the 6th says *Too many tries. Wait a minute.* (429); 35 backend tests | Chrome, `make test` | OK |
| 1.20 Google | Without a client ID nothing changed (above). With a fake client ID Google's button shows and opens Google's window (checked in 1.20). **The real sign-in was not tried** (it needs your client ID, see 5.1) | Chrome, phone | OK, waits for you |

**Numbers:** 899 app tests pass (`flutter analyze` and `dart format` are clean), 35 backend tests pass. The debug app builds (172 MB) and runs in the phone. No `.env`, key or secret is tracked by git, and `lib/` has no `print` or `TODO` (only `debugPrint` lines that never write a token). The Chrome journey had 19 checks; the backend log shows each call with its status, and every Android call is logged as `Android, sdk_gphone64_x86_64`. The test accounts, their emails and the counters of the limit were deleted afterwards.

**Problem found and fixed: you could not "use" `make mobile-emulator`.** (1) It only starts the phone: your shell history shows a plain `make mobile-run` after every start of the phone, and that opens **Chrome** (the default device), so the app never came to the phone. (2) A second `make mobile-emulator` while the phone is open did nothing, without any message: Android refuses (*Running multiple emulators with the same AVD is an experimental feature*), Flutter hides that message, and `make` printed nothing and said "ok". Now `make mobile-emulator` waits until Android is ready (or says *The phone is already running*) and tells what to run next, and the new `make mobile-run-phone` starts the phone if needed and runs the app in it (see 2.3 and 2.5).

**Found, not fixed (a problem of the emulator, not of our code):** the phone crashed by itself twice on 2026-10-22 (signal 11 in `libgfxstream_backend`, its graphics code, with the laptop's real GPU). I could not make it crash again on purpose. See 2.5 for what to do.

**Not tried:** `flutter run` itself (I never start it, it is your command: I built the same debug app, installed it and opened it in the phone); the real Google sign-in; the refresh of an old token live (above); iOS (no Mac).

**Open points (not bugs of Phase 1)**

- **Your Google check** (5.1), and then the Android client with the SHA-1 (later).
- **D4, your decision:** should the release app refuse a plain `http://` server address? Register and Log in send a password: over `http://` it travels in clear text.
- **The 1 px offset of the titles** (Plus Jakarta Sans): still waiting for your answer.
- **Backend gaps:** G17 (Register makes the account, then fails with a 500 when Mailhog is off), G18 (`ALICE@42.FR` is another account and `alice@42.FR` crashes), G7 (the Google token is not checked against our own client ID; it is real since 1.20, and it can be done early once your client ID exists), G20 (the profile accepts any list of genres, `ftp://` pictures and texts of any length), G21 (a second friend request to the same person is a 500, and the other direction is not checked).
- **Log out** (Phase 2) must also call `GoogleSignIn.instance.signOut()`.

### Phase 2 — Profile and friends (Settings, Profile, Edit, Friends, Find, Other profile)

| Done | ID | Mini phase (what we build) | Figma · Backend | Check |
|---|---|---|---|---|
| [x] | 2.1 | **Settings — the other cards (look).** Linked accounts, Security, This device, Log out button. (Linked accounts has only Google: the Facebook row is dropped, D2. This device shows the sample values of Figma until 2.2.) | Figma `17:49316` | Matches Figma. |
| [x] | 2.2 | **Settings — device info and log out.** Real platform, device and app version. Log out clears the login. | `POST auth/logout/` | The card shows your real device. After log out the old refresh token is refused (Swagger `refresh` gives 401). |
| [x] | 2.3 | **Change password** (sheet, look and live). | Figma `17:49383`. `POST auth/change-password/` | A wrong current password shows an error. The right one works, and the new password logs in. |
| [x] | 2.4 | **[BACKEND] `linked_providers` in `auth/me/` (G16).** | Gap G16 | `GET auth/me/` lists the linked accounts. A backend test. |
| [ ] | 2.5 | **Settings — link Google.** **Skipped for now (your decision, 2026-10-22): the Google sign-in is not enabled in the backend yet. Come back to it when it is.** Send the token *with* the login to link it. The pill says *Linked*. (Debug builds use the dev token.) | `POST auth/social/` with Bearer | Tap *Link* on Google: the pill becomes *Linked* and stays after a reload. |
| [x] | 2.6 | **Profile — top part (look).** Avatar, name, *Edit* button, *Public information* card with bio and genre chips. Hide what the API does not have: followers, Premium, stats, handle. | Figma `1:1569` (top). Section 5.10 | Looks like the top of the Figma page (without the hidden items). |
| [x] | 2.7 | **Profile — Friends-only and Private vault cards (look).** | Figma `1:1569` (middle) | Matches Figma for the parts we show. |
| [x] | 2.8 | **Profile — live.** Load, loading state, error with *Try again*. | `GET users/me/` | Alice shows her real bio and genres. With the backend stopped you see the error. |
| [x] | 2.9 | **Edit profile — look.** Avatar link, name, locked email, 3 privacy cards, genre chips. | Figma `17:48887` | Matches Figma. |
| [x] | 2.10 | **Edit profile — live.** Save the changes. | `PATCH users/me/` | Change the bio and Save: the Profile shows it. The email cannot be changed. |
| [x] | 2.11 | **Friends — look.** Tabs, rows, search box, empty state. | Figma `17:48989`, `17:49185` | Matches Figma. The *Sent* tab reuses the *Requests* look. |
| [x] | 2.12 | **Friends — live list.** | `GET users/friendships/` (status ACCEPTED) | Alice sees Bob and Bob sees Alice (from `make seed`). |
| [x] | 2.13 | **Friends — Requests tab** (look and live). Accept and reject. | Figma `17:49050`. `…/received/`, `…/sent/`, `…/accept/`, `…/reject/` | Send a request (Swagger): it appears. Accept: the person moves to *Friends*. |
| [x] | 2.14 | **[BACKEND] Friend request tampering (G2).** | Gap G2 | A sender who sends `PATCH status=ACCEPTED` is refused. A backend test. |
| [x] | 2.15 | **Find people** (look and live). The buttons *Add friend*, *Request sent*, *Friends*. | Figma `17:49097`. `GET users/search/?q=`, `POST users/friendships/` | A new user searches "bob" and taps *Add friend*: it says *Request sent*, and Bob sees it. |
| [ ] | 2.16 | **Someone else's profile** (look and live). A stranger sees the public info and a lock card. A friend also sees the friends-only text. | Figma `17:49214`, `17:49266`. `GET users/{id}/` | Open Bob as a stranger: locked. Open him as a friend: you read his friends-only bio. |
| [ ] | 2.17 | **Phase 2 check.** | | Alice sees Bob's friends-only text only after Bob accepts. |

### Phase 3 — Music and player (Track search, preview player, mini player, Now Playing)

| Done | ID | Mini phase (what we build) | Figma · Backend | Check |
|---|---|---|---|---|
| [ ] | 3.1 | **Track search sheet — look.** The 4 states: start, results, none, already queued. Fake rows. | Figma `17:49452`, `17:49571`, `17:49618`, `17:49663` | All 4 match Figma. |
| [ ] | 3.2 | **Track search — live.** Wait 400 ms after typing. Recent searches are saved on the device. | `GET music/search/?q=&limit=` | "daft punk" shows tracks with covers. "zzzxq" shows *No songs found*. |
| [ ] | 3.3 | **Play one preview.** One app-wide audio player (`just_audio`). A play button in each result row. Only one plays at a time. *You learn: stream.* | `preview_audio_url` (30 s) | Tap play: you hear 30 seconds. Tap another row: it switches. |
| [ ] | 3.4 | **Mini player bar** above the tab bar, on every tab. | Figma bottom bar (inside `1:779`) | Start a preview and change tabs: the bar stays and the progress moves. |
| [ ] | 3.5 | **Now Playing — look.** Hide what the API does not have (Lossless, output device, skip votes). | Figma `1:1906` | Matches Figma for the parts we show. |
| [ ] | 3.6 | **Now Playing — live.** Opens from the mini player. Play and pause, seek inside the 30 s, share text. | | Tap the mini player: same track and time. Seek works. |
| [ ] | 3.7 | **Phase 3 check.** | | Search "Daft Punk" and play a preview from any page. |

### Phase 4 — Events, service 1 (Events list, Create Room, Live room, Invite)

| Done | ID | Mini phase (what we build) | Figma · Backend | Check |
|---|---|---|---|---|
| [ ] | 4.1 | **[BACKEND] WebSocket login and visibility (G3).** The socket address takes `?token=<access>`. People who cannot see the event or playlist are refused. (Used by Phase 4 and 5.) | Gap G3 | Connecting without a token, or to a private event you cannot see, is refused. A backend test. |
| [ ] | 4.2 | **[BACKEND] Suggest-track check (G5).** Same visibility rule as voting. | Gap G5 | A user who is not allowed is refused when suggesting into a private event. A backend test. |
| [ ] | 4.3 | **Location helper.** Ask for permission, read the position (`geolocator`), distance in meters (same formula as the backend). | Section 5.6 | Unit tests for the distance. A button on `/dev` shows your position after you allow it in Chrome. |
| [ ] | 4.4 | **Events — look (top).** Title, radar button, search box, filter chips (they scroll sideways). | Figma `1:502` (top) | Matches Figma. The chips scroll sideways. |
| [ ] | 4.5 | **Events — look (cards).** *Live Near You* card, *Popular Tonight* cards, *Your Invitations* card. Fake data. | Figma `1:502` | Matches Figma. Hide what the API does not have (RSVP, Lossless, listener counts). |
| [ ] | 4.6 | **Events — live.** Load events and invitations. The chips filter on the phone: Live now, Nearby, Starting soon, Public. Text search. | `GET events/`, `GET events/invitations/` | The seed event *42 School Rooftop Party* is listed. A private event made in Swagger shows only for the invited user. |
| [ ] | 4.7 | **Create Room 1 — Room identity (look).** Title and description. (The cover picker is hidden: the backend has no cover.) | Figma `1:1098` (top) | Matches Figma for the parts we show. |
| [ ] | 4.8 | **Create Room 1 — Time and place (look).** Start, close, place and radius slider. | Figma `1:1098` (middle) | Matches Figma. |
| [ ] | 4.9 | **Create Room 1 — Voting rules (look).** The Public/Private switch and 3 rules: Everyone, Invited only, Location and time. | Figma `1:1098` (bottom). Section 5.4 | Matches Figma. Choosing *Location and time* shows the radius and window box. |
| [ ] | 4.10 | **Create Room 1 — form rules.** Keep the values. Title needed, close after start, the location rule needs a position (use mine). | Section 5.4 | Tests for the rules. Wrong values show messages. |
| [ ] | 4.11 | **Create Room 2 — Review (look).** Summary from the form and a bottom bar with *Edit* and *Launch*. | Figma `1:286` | Matches Figma. *Edit* keeps what you typed. |
| [ ] | 4.12 | **Create Room — live.** *Launch* sends the room and opens it. | `POST events/` | The new room is in the Events list and in Swagger. A bad value shows the server message. |
| [ ] | 4.13 | **Live room — look.** Header, now-playing card, *Suggest a track*, *Up Next* list. Hide skip votes and listener counts. | Figma `1:1355` | Matches Figma for the parts we show. |
| [ ] | 4.14 | **Live room — queue.** Load the room and its ranked queue, with my vote on each track. | `GET events/{id}/`, `GET events/{id}/queue/` | The seed room shows 3 tracks, highest score first. |
| [ ] | 4.15 | **Live room — vote.** Tap to vote, tap again to take the vote back. Send my position when the room needs it. Show the server text if it says no. | `POST events/{id}/tracks/{trackId}/vote/` | A vote changes the score by 1, and tapping again brings it back. Outside the radius you see the *outside the perimeter* message. |
| [ ] | 4.16 | **Live room — real time.** The new order and scores arrive by themselves (WebSocket). Reconnect with a growing wait and show the *Reconnecting…* pill. Keep my own votes. *You learn: sockets.* | `/ws/events/{id}/` (`QUEUE_UPDATED`). Figma `17:53682` | A normal window and an incognito window (two accounts): a vote in one moves the track in the other at once. |
| [ ] | 4.17 | **Live room — suggest a track.** Open the search sheet with the room as target. If the track is already queued, show the warning banner. | `POST events/{id}/tracks/`. Figma `17:49663` | A new song shows in both windows. The same song again shows *already in the queue*. |
| [ ] | 4.18 | **Invite friends (room).** Friend list with check circles and *Send invites*. | Figma `17:49787`. `POST events/{id}/invite/` | In a private room only the invited friend can open it. |
| [ ] | 4.19 | **Play the top track in a room** (decision D1: each phone plays the 30 s preview of the top track). | Decision D1 | Open a room: the top track plays with the mini player. |
| [ ] | 4.20 | **Phase 4 check.** | | Two accounts vote on one queue and both see the new order at once. The private, invite-only and location rules work. |

### Phase 5 — Playlists, service 2 (Library, Editor, Members)

| Done | ID | Mini phase (what we build) | Figma · Backend | Check |
|---|---|---|---|---|
| [ ] | 5.1 | **[BACKEND] `GET playlists/{id}/tracks/` works (G8).** | Gap G8 | The call returns the tracks (today it answers 405). A backend test. |
| [ ] | 5.2 | **[BACKEND] Members (G9).** List, remove, change role. `my_role` and `members_count` on the playlist. | Gap G9 | Swagger shows them. Backend tests. |
| [ ] | 5.3 | **[BACKEND] `added_by_name` on tracks (G10).** | Gap G10 | Tracks show who added them. A backend test. |
| [ ] | 5.4 | **Library — look (top).** Title, *New Playlist*, tabs, *Recently edited* card. | Figma `1:2093` (top) | Matches Figma. |
| [ ] | 5.5 | **Library — look (cards).** Playlist grid, *Shared with you*, empty state. | Figma `1:2093` | Matches Figma. |
| [ ] | 5.6 | **Library — live.** Load. Tabs on the phone: Your, Shared (needs `my_role`), Recently edited, Public. A 2×2 cover from the first 4 tracks. | `GET playlists/` | The seed playlist *Late Night Coding Radio* shows for Bob and Alice. |
| [ ] | 5.7 | **New playlist** (sheet, look and live). | Figma `17:49930`. `POST playlists/` | The new playlist is in *Your Playlists*. |
| [ ] | 5.8 | **Editor — look.** Header card, sync banner, track rows with drag handles. Hide what the API does not have. | Figma `1:2` | Matches Figma for the parts we show. |
| [ ] | 5.9 | **Editor — live read.** Load the tracks and the `version`. | `GET playlists/{id}/` | The seed playlist shows 3 tracks in order. |
| [ ] | 5.10 | **Editor — add and remove.** Add with the search sheet. Remove from the ⋮ menu. | `POST playlists/{id}/tracks/`, `DELETE playlists/{id}/tracks/{trackId}/` | Add a song: it shows at the end. Remove it: it goes. |
| [ ] | 5.11 | **Editor — drag to reorder (phone only).** `ReorderableListView` and a small function that finds the tracks above and below the dropped one. | Section 5.9 | Dragging works. Unit tests for the function (start, middle, end). |
| [ ] | 5.12 | **Editor — save the order (versions).** Send the move with the version we saw. On 409: reload and show *someone changed the order*. | `PUT playlists/{id}/reorder/` | A drag is saved. Change the order in Swagger first, then drag: the conflict card shows and the list reloads. |
| [ ] | 5.13 | **Editor — real time.** Other people's changes arrive by themselves (WebSocket). | `/ws/playlists/{id}/` (`PLAYLIST_SYNCED`) | Normal window and incognito window: a drag in one moves the row in the other. |
| [ ] | 5.14 | **Playlist settings** (sheet, owner only). | Figma `17:49986`. `PATCH playlists/{id}/` | Change the title: it updates in the list. |
| [ ] | 5.15 | **Members page** (look and live). Role pills. Menu *Make viewer* and *Remove*. | Figma `17:50042`. The calls from 5.2 | The members list is real. Remove works. |
| [ ] | 5.16 | **Invite friends (playlist).** Editor or Viewer. | Figma `17:49856`. `POST playlists/{id}/members/` | The invited friend can open (or edit) the playlist. |
| [ ] | 5.17 | **[BACKEND] Only the creator can edit or delete (G1)**, for events and playlists. | Gap G1 | Another user's `PATCH` or `DELETE` is refused. Backend tests. |
| [ ] | 5.18 | **Phase 5 check.** | | Two devices drag in the same playlist at the same time and end with the same order. The conflict card shows. |

### Phase 6 — Home, safety, polish

| Done | ID | Mini phase (what we build) | Figma · Backend | Check |
|---|---|---|---|---|
| [ ] | 6.1 | **Home — look (top).** Greeting, *Synced* chip, beacon card, 3 quick actions. | Figma `1:779` (top) | Matches Figma. |
| [ ] | 6.2 | **Home — look (lists).** Community queue card, curated events, *Based on Your Taste* row (it scrolls sideways). | Figma `1:779` | Matches Figma for the parts we show. |
| [ ] | 6.3 | **Home — live.** Events, the top track of the busiest live room, public playlists. | `GET events/`, `GET events/{id}/queue/`, `GET playlists/` | Home shows real data. |
| [ ] | 6.4 | **Profile — crates and rooms hosted.** My playlists and the count of my events. | Figma `1:1569` (bottom) | Profile shows real numbers. |
| [ ] | 6.5 | **Can't reach the server** page and the global *Reconnecting…* pill. | Figma `17:49434`, `17:53682` | Stop the backend: the page shows with *Try again*. The pill shows while a socket reconnects. |
| [ ] | 6.6 | **Loading, empty and error pass.** Go through every page and fix the missing states. | Section 4.4, rule 9 | A list of all pages, each with loading, empty and error checked. |
| [ ] | 6.7 | **[BACKEND] Logs show only my rows (G4).** | Gap G4 | `GET logs/` returns only my rows. A backend test. |
| [ ] | 6.8 | **[BACKEND] Safe defaults (G7, C6).** `DEBUG=False` by default, a real `SECRET_KEY` (no default text), check the Google token audience, and move the database password from `docker-compose.yml` into `.env`. | Gaps G7, C6 | The dev token is refused when `DEBUG=False`. `docker-compose.yml` has no password text. Backend tests. |
| [ ] | 6.9 | **Load test and report.** Run k6. Write down the machine (CPU, RAM) and the result. | `backend/benchmarks/load_test_k6.js`. Section 2.7 | The report says how many users it handles. |
| [ ] | 6.10 | **CI.** GitHub Actions: backend tests, `flutter analyze`, `flutter test`. | Section 2.7. Gap C4 | A green check after a push. |
| [ ] | 6.11 | **README and defense notes.** How to run it, what we chose and why, how AI was used. | Section 10 | A teammate runs everything from a fresh clone with the README only. |
| [ ] | 6.12 | **Final check with the subject.** | Section 9 | Every mandatory line in section 9 is ticked. |

### Phase 7 — Optional (only if Phase 6 is perfect)

| Done | ID | Mini phase (what we build) | Figma · Backend | Check |
|---|---|---|---|---|
| [ ] | 7.1 | **[BACKEND] Devices and delegation — the plan.** Tables, REST calls and one WebSocket, on paper first. | Section 5.11. Gap G14 | A short design note that you approve. |
| [ ] | 7.2 | **[BACKEND] Build it**, with tests. | | Swagger works for devices and delegation. |
| [ ] | 7.3 | **Delegation page** (look, then live). | Figma `1:2360` | Delegate to a friend, then revoke it. |
| [ ] | 7.4 | **Bonuses** (web, iBeacon, paid plan, offline). We plan them only when we get here. | Section 9 | |

---

## 9. Subject checklist

| Subject point | Where | Backend |
|---|---|---|
| Sign up with email or Google (the subject says Facebook *or* Google) | 5.1, 6.1 | Ready |
| Email check and password reset | 6.3, 6.4 | Ready |
| Link a Google account | 6.11 | Ready |
| Profile: public, friends, private, music taste | 5.10, 6.5 | Ready |
| Track Vote: public / private, invite license, location + time license, concurrency | 5.3–5.6 | Ready (needs G3, G5) |
| Playlist Editor: public / private, edit license, concurrency | 5.8, 5.9 | Ready (needs G1, G8, G9) |
| Control Delegation (needs 2 of 3 services only) | 5.11 | Missing, optional |
| App is only a remote control, server address can be changed | 4.4, 6.11 | OK |
| API documentation | Swagger at `/api/docs/` | Ready |
| Protect users, brute force, logs with platform, device, version | G1–G7, headers (2.6) | Partly |
| Measure how many users it can handle | 2.7 | Script exists. Run it and write the report. |
| Agile, tests, CI, secrets only in `.env` | 2.4, 2.7, C1, C4 | Missing |
| Bonus: web, iBeacon, paid plan, offline | Phase 7 | Not started |

---

## 10. Be ready to explain

The subject says each person must be able to explain and defend the choices (and be open about AI use). Know these:

1. **Why Flutter:** one code base for Android and iOS (and web as a bonus).
2. **Why REST and JSON:** simple, easy to document with Swagger, works for any client. **Why WebSocket** only for live parts: the server can push changes.
3. **Why Postgres and Redis:** Postgres for related data and transactions. Redis to send live messages to every backend process.
4. **How votes stay safe:** the database locks the track row (`select_for_update`). A user has one vote per track. The score changes in one atomic step. Tapping again removes the vote.
5. **How playlist editing stays safe:** every reorder sends the `version` it saw. If the version changed, the server answers 409 and the app reloads. Positions are fractions, so one move changes one row.
6. **How licenses work:** flags on the event (`requires_invite_license`, `requires_geo_time_license`). The server checks them on every vote. Distance uses the haversine formula. The time window is checked too.
7. **How users are protected:** JWT with refresh rotation and blocking, Argon2 password hashing, privacy tiers decided on the server, audit logs. The calls that can be abused (login, register, forgot-password, resend-verification) are rate limited, counted in Redis (G6, made in 1.19).

---

## 11. Small glossary

| Word | Meaning |
|---|---|
| REST / JSON | Normal web calls (`GET`, `POST`…) that send and receive text in JSON format |
| WebSocket | A connection that stays open, so the server can send news without being asked |
| JWT / token | A signed text that proves who you are. Access = short life. Refresh = gets a new access token. |
| License (in this subject) | A rule about who may do something, for example "only invited people can vote" |
| Geo-fence | A circle on the map. You must be inside it to vote. |
| Concurrency | Many people changing the same thing at the same time |
| Optimistic concurrency | Send the version you saw. If it is old, the server says 409 (conflict). |
| Fractional position | Order numbers like 1000, 1500, 2000, so you can insert between two items by taking the middle |
| Daphne / ASGI | The server program that can run REST and WebSocket together |
| Mailhog | A fake mailbox for development. It shows the emails the backend sends. |
| Mini phase | One small step of the work: one page, or a part of a page. The big Phases 0–7 are cut into mini phases (part 8). |
| Widget | A piece of the screen in Flutter: a button, a text, a whole page. You build a page by putting widgets inside widgets. |
| State | Data that can change while the app runs (for example the text in a field). When it changes, the screen redraws. |
| Provider / notifier (Riverpod) | A place that holds some state (for example "who is logged in") so many pages can read it. A *notifier* is the class that changes it. |
| Router (go_router) | The map from addresses (`/events`, `/settings`) to pages. |
| Interceptor (Dio) | A small helper on every web call. It can add headers, turn errors into messages, or retry a call. |
| Hot reload | Flutter shows a code change on the screen in about a second, without restarting the app. |
| `pubspec.yaml` | The file that lists the packages, fonts and pictures of the app. |
| Stream | A flow of values over time, for example the audio position or the messages of a WebSocket. |
| Fake data | Sample values we use to draw a page before the backend is connected. |
