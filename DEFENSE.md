# Notes for the defense

The subject says that each member must be able to **explain and defend every choice**, and must be
**open about the use of AI**. These notes are the short version; every detail (and every step of the
work, with what was checked) is in [`plan.md`](plan.md). How to run it: [`README.md`](README.md).

## 1. The choices, and why

**The app**

- **Flutter** — one code base for Android and iOS (and the web, which we used to test in Chrome).
- **Riverpod** — the data that several pages share (who is logged in, the rooms, the playlists, the
  player) lives in *providers*; a page *watches* what it needs and is drawn again when it changes. Each
  list has its three looks: loading, empty, error (checked page by page in 6.6).
- **go_router** — every page has an address (`/events/<id>`, `/playlists/<id>`), so a reload of the
  browser or a link opens the right page; one *guard* function decides who may open what (signed in or
  not, server reachable or not).
- **Dio** — one HTTP client with *interceptors*: it adds the 3 headers of the logs and the login token
  to every call, renews an old token once and tries again, and turns every failure into one sentence for
  the user.
- **The design** — the pages follow the Figma file. Each page was compared with the Figma picture in a
  real Chrome (the places, the sizes, the colors), and what the backend has no data for is **not drawn**
  (no fake data: rule 10 of the plan).

**The backend**

- **REST + JSON** — simple, works for any client, documented by Swagger (`/api/docs/`).
- **WebSockets (Django Channels)** only for the live parts: the queue of a room and the playlist that is
  being edited. The app reads with REST first, then listens; when the connection is lost it waits (1,
  2, 4, 8, 16, then 30 seconds), reads again with REST and connects again, and shows *Reconnecting…*.
- **PostgreSQL** for the data that belongs together (transactions, locks); **Redis** to pass the live
  messages between the backend processes, and to count the tries of the login.
- **Votes stay right with many people:** the database locks the row of the song
  (`select_for_update`), one vote per user and song, the score changes in one step; a second tap takes
  the vote back.
- **Editing a playlist together:** every move sends the version of the playlist that the phone saw. If
  somebody changed it first, the server answers **409** and the app loads it again. The positions are
  fractions (a song between 1000 and 2000 gets 1500), so one move changes one row.
- **Music Control Delegation** (the third service): a *device* is one copy of the app where the
  user is logged in (a random id kept on the device). The license is given **per device** to an
  **accepted friend**, with a scope (play and pause, the song, or both); the server checks the scope
  and the friendship at **every** command, and a friendship that ends ends the licenses. The device
  keeps a socket open while the user is logged in: the commands come on it and it tells what it
  plays; revoking closes the socket of the friend at once.
- **Licenses** (subject): a room can be invite-only, and/or open only inside a place (a circle on the
  map, distance by the *haversine* formula) and a time window. The server checks them at every vote.

**Security**

- JWT tokens (short access token, refresh token that changes at each use and is blocked after), Argon2
  passwords, the email checked before the first login.
- Privacy decided **on the server**: public, friends only, private — a field is never sent to somebody
  who may not see it.
- Gaps found and fixed (the list is in `plan.md`, part 7): only the creator may change or delete a room
  or a playlist (G1), the sockets check the login (G3), the login and the forms are limited against
  brute force (G6), the logs give a user only their own rows (G4), and **safe defaults** (G7, C6):
  `DEBUG` off unless `.env` says so, no default `SECRET_KEY`, no password in `docker-compose.yml`, a
  Google token must be made for our own client ID. The backend check (2026-10-28) fixed the rest: a new
  password ends every other login and change-password is limited (G19), one friend request between two
  people (G21), an email is the same whatever its capitals (G18), only friends are put in a playlist or
  invited to an event (G25), a profile has limits (G20), the music search says when Deezer is down
  (G22), Register keeps no account when the email cannot be sent (G17), and the backend packages
  have exact versions (C7).
- **No secret in git:** every key and password is in `.env` (ignored by git); `.env.example` has none;
  the CI makes its own key at each run. The passwords of the demo accounts (`make backend-seed`) are in
  `.env` too (`SEED_USER_PASSWORD`, `SEED_ADMIN_PASSWORD`; `make env` makes random ones) and the command
  stops if they are missing; they are not in the code, the README or the plan. The tests of the backend use
  throwaway passwords for users that only exist in the test database. The first versions of
  `settings.py` and `docker-compose.yml` had default development values for `SECRET_KEY` and the database
  password (they are in the git history, never used on a real server): both are gone from the code and
  each computer now makes its own random ones.
- **The profile photo** (8.1, 8.8): the backend opens the file with Pillow and keeps only a new drawing of
  it (a square of 512 pixels, no EXIF, a random name). No client can write the address of a picture (so a
  profile cannot make the phones of others load a web address), and `/media/` gives only these pictures.
- **Only the backend is open to the network** (C8, 2026-10-30): the database, Redis and Mailhog answer
  only on this computer, and the local database has a new random password (in `.env`).
- **Every request is logged** (subject): platform, device and version of the app, in three headers, and the actions that make no
  call of their own (play, pause, the next song...) are sent to `POST /api/logs/` (2026-11-18).

**The other hazards, and what protects from them** (subject V.6: *identify other hazards and explain the practicable protections*)

| Hazard | What protects from it today | What a real server adds |
|---|---|---|
| **Brute force** of the login and the forms | Limits counted in Redis for each address: 5 log ins and 5 registers a minute, 3 *Forgot password* and 3 *Resend* a minute, 5 changes of the password a minute; the header `X-Forwarded-For` is not believed for the limits (`NUM_PROXIES: 0`). Passwords hashed with Argon2. | A lock of the account or a captcha after many failures; limits at the proxy too. |
| **Session theft** (a stolen token) | An access token lives 60 minutes; the refresh token changes at each use and the old one is refused; *Log out* blocks it; a new password ends every other login (G19). The phone keeps the tokens in its secure storage (Keychain, Keystore). | HTTPS everywhere (next line), shorter access tokens, the list of the logins of a user with a button to end one. |
| **Listening on the network** (man in the middle) | Nothing on the computer of the demo: the app talks `http://` on the local network. | The backend behind HTTPS (a reverse proxy with TLS, `wss://` for the sockets, HSTS), and the release app refuses `http://` (decision D4). |
| **The token in the address of a WebSocket** (`?token=`) | A browser cannot put a header on a WebSocket, so the token is in the address; it is an access token (60 minutes), checked before the socket opens. | The proxy does not log the query strings, or the token goes in the first message. |
| **Reading the data of others** (another id in an address) | Every list and every object is filtered on the server by who asks (`events_visible_to`, `playlists_visible_to`, the rows of the log of the user only); a private room or playlist is a 404 for the others (nobody learns that it exists); only the creator changes or deletes (G1); the friends-only and private parts of a profile are never sent to who may not see them; a friend request cannot be accepted by its sender (G2). | — (the rules are in the backend, and tests cover each case). |
| **SQL injection** | Only the ORM of Django (parameterized queries): no raw SQL in the code. | — |
| **Script injection** (XSS) | The app draws text with Flutter widgets, never HTML; the pages of the backend (the link of the email) are Django templates that escape every value; a picture address is an uploaded file of the backend or an `http(s)` address (never `javascript:` or `data:`). | A Content-Security-Policy on the pages of the backend. |
| **A file that attacks** (the profile photo) | Pillow opens it and the backend keeps only a new drawing of it (512 pixels, no EXIF, a random name); 5 MB and 5000 x 5000 pixels at most, 20 an hour; `/media/` serves only these files. | A CDN for the files. |
| **A flood** (denial of service) | Limits on the costly calls (60 commands to a device a minute, 120 actions of the log a minute, 20 photos an hour); the live socket reads at most 1 KB and closes a connection that is silent for 60 seconds. | Limits at the proxy for every address, more server processes and a connection pool (D5, measured in `REPORT.md`), a CDN. |
| **Finding who has an account** | *Forgot password* and *Resend* answer the same whether the email exists or not; *Log in* says *Invalid email or password.* in both cases. (*Register* must say that an email is taken.) | A captcha on Register. |
| **Secrets in the code** | Every key and password in `.env` only (ignored by git; `.env.example` has none; `make env` makes random ones; the CI makes its own key); `DEBUG` off by default; the dev Google token works only with `DEBUG=True`; a Google token must be made for our client ID (`aud`), by Google (`iss`), with a verified email. | A secret manager. |
| **The database or Redis open on the network** | Only the backend (8000) is open; Postgres, Redis and Mailhog answer only on this computer (C8), with a random database password. | A private network between the servers. |
| **Two people at the same moment** | A vote locks the row of the song (`select_for_update`, one vote per user and song); a move sends the version of the order (409 for an older one); the clock of a room locks the row of the room. | — |
| **False headers in the log** | The platform, the device and the version are what the app says: a modified client can lie, so the log is a trace, not a proof (the IP of a row believes `X-Forwarded-For`). | The proxy writes the real IP; a check of the app by the store (Play Integrity, App Attest) if the log must be trusted. |
| **Old libraries with known holes** | Exact versions (`requirements.txt`, `pubspec.lock`): a build is the one that was tested. | A bot that proposes the updates (Dependabot) and `pip-audit` in the CI. |
| **CSRF** | The API reads the login from the header `Authorization`, never from a cookie, so another site cannot use it; the admin of Django has its own CSRF check. | — |

**Checks**

- **Tests:** about 6,000 tests for the app (`flutter test`, 362 files) and 600 for the backend (`make backend-test`), on 2026-11-18.
- **Deliberate breaks:** after each step, a small program changed the new code one line at a time
  (a number, a color, a condition) and ran the tests: a change that no test noticed meant a missing test
  (or a line that does nothing, which was removed).
- **Real checks:** each step was also tried in a real Chrome against the real backend (logged in as the
  demo users), with the data of the check deleted at the end.
- **CI:** every push runs the backend tests (with Postgres and Redis), `dart format`, `flutter analyze`
  and `flutter test` (`.github/workflows/ci.yml`).
- **Load test** (subject V.7): [`backend/benchmarks/REPORT.md`](backend/benchmarks/REPORT.md). The script has a step for
  each of the **3 services** (Vote, Editor, Control Delegation; Delegation was added on 2026-11-17). The numbers
  below are the first measure, with **2 services**; the run with the three is still to do (a command, in the
  report). On this
  laptop (i5-13500H, 16 threads, 15 GB), as the backend runs today, **10 very busy users** (about
  **100–200 real people**) stay under 400 ms for 95% of the requests; the limits are one server process
  and the 100 connections of Postgres. With 8 server processes (measured as an experiment): 50 busy users
  (about 500–1,000 people). See decision D5.

## 2. The decisions

| | Question | Status |
|---|---|---|
| D1 | Who plays the music in a room? | **Every phone plays the same song at the same moment**, by **the clock of the room** that the backend keeps (changed on 2026-11-18, it closes gap G11): see *Live room: the questions to expect*. (Before: every phone played the top song alone.) |
| D2 | Google only, or Google and Facebook? | **Google only** (decided 2026-10-22). A real Facebook token is refused by the backend. |
| D3 | The third service (delegation)? | **Yes** (decided 2026-10-28): designed in 7.1 (`plan.md` 5.11) and built in Phase 7. |
| D4 | Should the release app refuse plain `http://`? | **Open.** |
| D5 | How should the backend run under load (more processes, a connection pool)? | **Open** (measured in 6.9: 5 times more users with 8 processes). |

## 3. What is not done (be ready to say it)

- The bonuses: **done** are multi-platform (VI.1), **Free and Premium** (VI.3) and **offline mode** (VI.4); **not built** is the iBeacon (VI.2). The plan is in `plan.md` (7.6 and 9.1).
- **Premium** has one thing that Free has not: choosing who can edit a playlist. There is no payment (a switch, on purpose: it is a demo of two offers).
- **Offline** works for the Library and the events (read) and for adding, removing and moving songs in a playlist. A **vote** or a **room** needs the server on purpose (the backend checks the invitation, the place and the time).
- A room plays **30-second previews** (the only sound that Deezer lets the app play), one after the other: it is not the whole song, and the sync is a **fraction of a second** (measured: 7 ms between two phones with clocks 5 seconds apart), not a sample-exact one. A browser that has never been touched may refuse to play a sound by itself (the user enters the room with a tap, which is enough in Chrome).
- The backend does not give the **status of a room** or a server search (G12); the app computes them.
- **Google on a phone:** the Google sign-in and the link of Google work in the browser (the client ID of the team, in `.env`). A
  phone needs its own client in Google Cloud (Android: the package `com.musicroom.app` and the SHA-1 of the computer that builds
  the app; iOS: an iOS client ID): not made yet, so a demo of Google is made in Chrome.
- The load test measures the REST requests only, not the WebSockets.
- The **load run with all 3 services** is not made yet: the first measure (2026-10-28) has Vote and Editor only.
  The script, the data and the summary already have the third step (`run_load_test.sh`, then paste the table in
  `REPORT.md`).

## Google sign-in and the profile picture: the questions to expect

- **What picture does somebody get who signs in with Google?** The one of their Google account (the same as in Gmail), at **every** sign in (`adopt_social_picture`, `apps/authentication/services.py`): a new account, an account that was made with an email and signs in with Google for the first time, an account that signed in before, and the account that was just linked from Settings. A new picture in Google is the new picture here at the next sign in.
- **And if the user chose a photo in the app?** An **upload always wins**: it is what the user chose, and a sign in with Google does not replace it. When the user removes the photo, the picture of Google comes back at the next sign in with Google.
- **Is it sharp?** Google gives its pictures at 96 pixels (`...=s96-c`); the backend asks for 256 (`...=s256-c`), so the big picture of the profile is sharp on a screen of high density.
- **Where does the user see their picture?** **Everywhere a person is drawn**: the round button at the top right of every page (Create Room and its review, Now Playing, Settings, the friends, the playlist sheets: `MyProfileButton`), the header of the tabs (`MyAvatar`), the Profile page, the lists, the *Hosted by* face of the review of a room and the collaborators of a playlist. It was a cyan icon in the top bars of the design until 2026-11-18: that button now reads the profile of the user, and it shows the cyan person only while the profile loads, when there is no picture, when the profile cannot be loaded, or before the log in (no call to the backend is made then). A Premium account has its ring on it, like everywhere.
- **Is it safe?** Only a web address (`https://` or `http://`) of at most 1000 characters is kept (never `javascript:` or `data:`); the column was 200 long, and an address of Google that was longer answered 500 (now 1000). A Google account with no picture changes nothing: it never takes away the picture of the user.

## Linking Google: the questions to expect (subject V.1)

- **Where?** *Profile → the gear (Settings) → Linked accounts → Link.* On a phone the window of Google opens; in a browser the card
  shows the button that Google draws (*Continue with Google*: on the web only that button can start a sign-in of Google). Then the
  card says **Linked**, with the email of the Google account.
- **How does the backend know that it is a link, not a log in?** It is the same `POST /api/auth/social/`, but sent **with** the login
  of the user (`Authorization: Bearer`): the backend then links the Google account to that user and answers `{message, user}`, with no
  new tokens. Without the login the same call is a log in.
- **And the email under *Linked*?** It is the email **of the Google account**, which can be another one than the email of the user: the
  backend keeps it (`SocialAccount.email`, updated at every link and sign in) and gives `linked_accounts: [{provider, email}]`.
- **A Google account that is already linked to another account of Music Room?** The backend refuses it (one Google account belongs to
  one account) and the app says *This Google account is already linked to another Music Room account.* The other account keeps it.
- **Before the log in?** There is nothing to link: the button is pale, and the app does not ask the backend.
- **And then?** The user can sign in with Google or with the password, the same account; the picture of Google becomes the picture of
  the profile if the user has no photo of their own.

## The logs: the questions to expect (subject V.6, *any action on the mobile application must generate logs*)

- **What is logged?** Every call of the API, by a middleware, with the platform, the device and the version of the app (the headers
  `X-Client-Platform`, `X-Device-Model`, `X-App-Version`), the user, the address, the answer and the time. **And** the actions that
  make no call of their own, because the phone does them alone: the player (`player.play`, `pause`, `resume`, `next`, `previous`,
  `seek`, `stop`), the look (`settings.theme`), the address of the server (`settings.server`) and the opening of the app (`app.open`).
  The app sends them to `POST /api/logs/ {action, detail}`, and the middleware writes them like any call (the columns `action` and
  `detail`).
- **Where do I see them?** `/admin/` → *Audit logs* (a filter by action), or `GET /api/logs/` for the rows of the user.
- **What is not logged, and why?** The end of a song that goes to the next one (the user did nothing), a command of a friend on a
  device (the call of the friend is logged, with the friend), the clock of a live room, and the *are you there?* of the strip of the
  offline mode (`/api/health/`, every few seconds: noise, not an action).
- **Can a client fill the log with junk?** Only the actions of the list are taken (400 for another name), a detail has 200 letters at
  most, and 120 actions a minute (429 after). A modified client can lie about its device: the log is a trace, not a proof.
- **And without the network?** An action that cannot be sent is dropped (a queue for the log would cost more than it gives).

## Playing a playlist while it is modified (the correction sheet: *the playlist can be played while it is modified*)

- **What happens when somebody moves a song while I listen to the playlist?** The queue of the player **follows the playlist**: the
  songs that come next are the ones of the playlist now. The song that plays is never cut. A song that was moved keeps its place in the
  queue; a song that was removed plays to its end, then the song that took its place comes next; a song that is twice keeps the nearest
  place (`PlayerController.followQueue`).
- **And if I close the editor?** The live link of the playlist (its WebSocket) stays open as long as its songs play, so the queue goes
  on following. It closes when the music of the playlist stops.

## The API: the questions to expect

- **Is it consistent?** One rule for every address: plural nouns, small letters joined by `-` (`forgot-password/`, `accept-invite/`),
  and an id has the name of what it is (`{event_id}`, `{playlist_id}`, `{user_id}`); a test checks the rule on every address of the docs.
- **Are the WebSockets documented?** Yes, in the text at the top of `/api/docs/` (the schema of Swagger can only describe the HTTP
  calls): the 4 addresses, who may open them, every message with its fields, the ping and the close codes. A test fails when a socket of
  the backend is not written there.

## Live room: the questions to expect (everybody hears the same song at the same moment)

- **What does the user see?** The big card of the room shows the song that plays now, with the badge **LIVE** where the play button was. Nobody can pause, move or skip it (no button, and the player ignores it): the room goes on until its end. The room that did not start, or that is over, plays nothing. The sound stops when the user leaves the room.
- **Who decides which song plays, and when?** The **backend** (`apps/events/playback.py`), not the phones. The room plays from the start of its time window to its end (a room with no window plays all the time). Songs play one after the other, **30 seconds each** (a preview), with no gap. The next song is **the one with the most votes among the songs that did not play yet in this turn of the list** (the oldest first for the same score), counted when the song starts. A song suggested while the room plays is in the turn at once.
- **What if the songs end before the room does?** The **list starts again from the top** (a new turn): the room never goes quiet before its end. A room with no song waits, and starts the moment the first one is suggested.
- **How is everybody on the same second?** Every answer carries the **time of the server**. A phone does not trust its own clock: it measures the difference to the server clock from every message (the answer of the clock, the pong of the socket), keeps the last 8 and uses the biggest, which is the one of the quickest message (a slow message loses time on the road), and it plays the song from `now (server) - started_at`. **Measured on the real backend with three phones whose clocks were +3 s, -2 s and +10 minutes:** the two first started the same song at the same place 7 ms apart (24.273 s and 24.266 s), the clock difference was found with an error of 30 ms, and all three phones changed to the next song within 1 ms.
- **What if a phone loads the song slowly?** The place is read **after** the song is loaded (not when it was asked), so a phone that waited 3 seconds for the sound starts 3 seconds further and is on time. A phone that drifts by more than 0.7 second (a sound that waited to fetch data) is moved back to the clock (at most once in 4 seconds); a sound that something else paused (the browser, another app) is played again.
- **How does the clock work, with no process of its own?** The state is **computed when somebody asks** from the last moment that was saved (`playback_track`, `playback_started_at`, `playback_cycle` of the room; `last_played_cycle` of each song), and saved again; the row of the room is locked meanwhile (`select_for_update(of=('self',))`: only the room is locked, because PostgreSQL does not lock the empty side of a join), so two calls at the same moment cannot play two different songs. If nobody asked for an hour the clock goes through it at once (whole turns of the list are skipped with a division). Each WebSocket connection of a room waits until its song ends and asks the clock, so every listener gets the next song at the same moment; a **suggestion** that starts a room that waited tells everybody by the channel layer.
- **And if the socket is lost, or the message does not come?** The phone asks `GET events/{id}/playback/` when the song ended and a second and a half went by with no message, and when it comes back from the background. A phone that slept and gets an old answer plays nothing: it asks what plays now.
- **And if the backend cannot give the clock (an older backend, an error)?** The room cannot play, and the app does not stay silent: the page shows **one** message (a backend that answers 404 is an older version: *update the backend*; a 500 says that the server could not tell what plays), and the phone asks again by itself after 3 seconds, then 6, 12, 24 and every 30 seconds at most, so the room starts to play when the backend is well again. A phone with no network is told by the red strip of the app, not by this message. *(This happened once: the backend in Docker had not been restarted after the clock was added. Daphne does not reload, so a backend in Docker is restarted after every change.)*
- **Why do the backend tests run on PostgreSQL?** Because SQLite hid a real bug: `FOR UPDATE` on the empty side of a join is refused by PostgreSQL only. The CI runs the tests on Postgres and Redis, and `make backend-test` runs them in the container.
- **What does a vote do?** It changes the **next** song, never the one that plays. A song that played in this turn waits for the next turn, even if it gets all the votes.
- **Why 30 seconds?** The preview of Deezer is the only sound that the app can play (the subject says that the SDK must not do the work, and it gives no more). A song with no preview and no Deezer id is skipped.
- **Is it in the API docs?** Yes: `GET /api/events/{id}/playback/` (the type `PlaybackAnswer`), and the message `PLAYBACK` of the socket carries the same fields.

## Free and Premium: the questions to expect (bonus VI.3)

- **What are the two offers?** *Free* and *Premium*, and the user switches in Settings > Subscription (both ways). There is **no payment** on purpose: it is a demo, so an evaluator can try both in a minute.
- **What does Premium give?** One functionality of the Playlist Editor: **choosing who can edit**: the switch *Only invited people can edit* and the role *Editor*. Free can listen, vote, make playlists, add and move songs and share a playlist as a *viewer*. The subject's example is the Playlist Editor.
- **Is it only in the app?** No. The **backend** decides (`core/plans.py`): a Free user who makes one of those calls gets a **403** with the sentence and the code `premium_required`; the app only offers the switch. (A modified app cannot get around it.)
- **Does the mandatory part still work on Free?** Yes: playlists, songs, order, visibility, the viewer role and the concurrency are all Free. The demo accounts (`alice`, `bob`) are Premium, so a test of the license and of the editors has no step more. A new account is Free.
- **What if the owner goes back to Free?** Nothing is taken away: the license, the editors and the playlists stay, and an editor keeps editing. Free only stops the owner from adding **new** editors or turning the license on again. The offer of the *owner* counts, not the one of an editor.
- **Why no more limits (a number of playlists...)?** One clear functionality that is checked everywhere is better than many numbers that nobody can see. More can be added in `core/plans.py`.
- **How do I see that an account is Premium?** Its profile has the badge **Premium account** under the name and its picture has a **ring of the primary color** (big with a soft halo on the Profile tab, the Edit Profile page and the page of that person; thin on every small picture of that person: the top of every tab, the friends and their requests, the notifications, the members of a playlist, the host of a room, the people of the devices). A Free account has neither. Try it with `alice@42.fr` (Premium): *Settings > Subscription > Switch to Free*, and the badge and the ring go; *Switch to Premium*, and they come back.
- **Is the offer of a user public?** Only a yes or no, next to the picture of the person in every answer (`is_premium`, `sender_is_premium`, `user_is_premium`, `creator_is_premium`: like a badge on other platforms), so the app can draw the ring. The name of the offer (`plan`) is only for its owner, and nothing about payment is stored or shown (there is no payment).

## Offline mode: the questions to expect (bonus VI.4)

- **What can the user do offline?** Read the playlists and events they saw last; add, remove and move songs. The changes are kept on the phone and shown at once (*Waiting to sync*).
- **How do you know the phone is offline?** From what the app sees of the server: the live socket (ping and pong) and its own calls. A failure is only a **doubt**, settled by one `GET /api/health/`: any answer means *the server is there*, only silence means *offline*. A phone can show full bars and not reach the server, so the network chip alone would be less true: the app trusts the answer of the server, and uses the network of the device (in a browser, `navigator.onLine`) only to say *offline*, never to say that the server is there.
- **How does the user see it?** A small **red strip** says *You're offline* as long as the connection is lost (at the bottom of a phone, at the top of a wide window; *Retry* asks the server now). When it is back the strip turns **green**, says *Back online* (and what was synced), and goes away after **5 seconds**. It is **live**: the app keeps a **WebSocket** (`ws/live/`, no login) open and pings every 4 seconds, so the strip turns red the moment the server stops (or after 3 seconds without a pong, for a network that goes without a signal) and green about a second after it is back, **without the user doing anything and without any REST call**. (It rests while the app is in the background.) **It does not flash:** a socket that closes or a call that fails is only a doubt, settled by one `GET /api/health/` (no login, not logged); any answer means *the server is there*, only silence means *offline*. **WiFi off = red:** in a browser the app follows `navigator.onLine`, so a backend on the same computer does not hide that the network is gone, and the calls then fail at once so the saved copy and the queue work as for a real outage.
- **Why a WebSocket and not asking every few seconds?** A call of the REST API only tells what happened when it is made, so an app that waits would show *online* while the server is gone. A socket that stays open closes the moment the server stops, and the ping/pong covers a network that dies silently. It also costs nothing in the log of the requests (`audit_logs` logs the REST calls only) and nothing in the database.
- **What if the server does not know sockets (a proxy, an older backend)?** The socket is refused, but the one question `GET /api/health/` finds that the server is there (even a 404 is an answer), so the strip does not move and the socket is tried again less and less often (1, 2, 4, 8, 16, then every 30 seconds). The calls of the REST API still tell it when the server is really gone.
- **Why is `/api/health/` not in the audit log?** The subject asks for a log of *every action* of the user. The question *are you there?* is not an action: the app asks it by itself, every few seconds while it is offline, and it would fill the log with noise. It has no login, no data and no database query (a test checks 0 queries and that other calls are still logged).
- **What if two people change the same playlist?** The order has a **version**. A move is sent with the version the phone saw; if somebody moved first, the server says 409 and **the other person wins**: the phone's moves in that playlist are dropped, the editor reloads and says so (*Order Conflict Resolved*). Adding and removing songs do not conflict (a song twice is allowed; a song already removed is simply gone).
- **What about old data?** A saved copy older than 7 days is not shown; every answer replaces the copy; after a sync every page reads the server again; log out erases the copy and the queue.
- **What is lost when there is no network?** Nothing the user did: a dropped connection or a busy server keeps the change in the queue. A change is dropped only when the **server says no** (not allowed any more, playlist gone), and then the user is told.
- **Why not votes?** A vote must be checked by the backend (invitation, place, time of the room). Counting it offline and fixing it later would show a wrong score.

## 4. How AI was used

> **To check and complete by the team before the defense** (the subject: *clearly identify what was
> generated by AI tools*). What follows is read from the git history; the lines marked *(team)* are for
> you to write.

- **The first version of the backend** came in the first commit (2026-10-16, by elmahdidiab).
  *(team: how it was written, and with which tools.)*
- **The design** is the Figma file. *(team: who made it, and how.)*
- **From 2026-10-19 on, 131 of the 133 commits were made with Claude Code** (an AI coding assistant;
  each of these commits says `Co-Authored-By: Claude`). It wrote, from the plan and the Figma file:
  `plan.md` and `mini-phases-darija.md`, **the whole Flutter app** (`mobile/`: the code and its tests),
  the changes of the backend after the first version (the gap fixes, their tests), the CI, the load
  test and its report, and these documents.
- **How the work was led:** the plan cut the work into small steps (113 *mini phases*, each about one
  page or less). For each one the AI wrote the code, the tests, the deliberate breaks and a real check in
  Chrome, and stopped; the human **asked for each step, checked it, and took the decisions** (for
  example D2, Google only), and the changes of the backend were made only when they were asked for.
  Every step is written down in `plan.md` (what was made, what was found, how it was checked) and
  explained in Darija in `mini-phases-darija.md`, to be able to explain it.
- *(team: what you reviewed, changed or decided yourselves; what you learned; where the AI was wrong
  and how you saw it — `plan.md` has many "Found while making it" notes.)*

## 5. A demo in 10 minutes

1. `make env && make backend-up && make backend-seed`, then `make mobile-run` (Chrome) — and a second window in
   **private mode**.
2. Log in as **alice@42.fr** in one window and **bob@42.fr** in the other (`<SEED_USER_PASSWORD>`).
3. **Music Track Vote:** both open *42 School Rooftop Party*: **both windows play the same song at the
   same second** (the badge *LIVE*, no pause button; the room has no time window, so it plays all the time);
   Bob suggests a song (the Deezer search), Alice votes: the order changes in both windows at once, and the
   song with the most votes plays next, in both, when the 30 seconds of the song end. Stop the backend (`docker stop
   musicroom_backend`): *Reconnecting…*; start it again: the room comes back by itself.
4. **Music Playlist Editor:** both open *Late Night Coding Radio* (Bob is the owner, Alice an editor);
   one moves a song: the other sees it move. Change the role of Alice to viewer in *Collaborators*.
5. **Privacy:** Alice writes her three texts in Profile → *Edit*; then Bob (her friend) opens her
   profile: he sees the public and the friends-only parts, never her private notes.
6. **The logs:** http://localhost:8000/admin/ (`admin@musicroom.local`) → *Audit logs*: the platform,
   the device and the version of every request, and the actions of the player (`player.pause`...: a filter by action).
7. **Link Google:** a new account (email and password), then *Settings → Linked accounts → Link*: the card says *Linked* with the
   email of the Google account (in Chrome, with the client ID of the team in `.env`).
8. **Load test and CI:** `backend/benchmarks/REPORT.md`, and the tab *Actions* on GitHub.
