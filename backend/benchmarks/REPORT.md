# Load test report (subject V.7, "Ramp-up")

How many people can use Music Room at the same time? The subject (V.7) asks for *the number of users
that can simultaneously use your 3 services*. The test has a step for each one: **Music Track Vote**,
**Music Playlist Editor** and **Music Control Delegation** (added on 2026-11-17). It runs on the real
backend, and the report says where the limit comes from.

**Two measures, and what is in each:**

| | Services in the test | Measured | Where |
|---|---|---|---|
| **First test** | Vote and Editor (`LOADTEST_SERVICES=vote,editor`) | 2026-10-28 (mini phase 6.9), on the Fedora laptop below | all the tables of this page |
| **All three services** | Vote, Editor and **Delegation** (the default of the script) | **Not run yet** (see *The third service* below) | to add under that title |

## The machine

| | |
|---|---|
| Where | **On premise**: one laptop (no cloud) |
| CPU | Intel Core i5-13500H (13th gen): 12 cores, 16 threads, up to 4.7 GHz |
| RAM | 15 GB |
| System | Fedora Linux, kernel 7.2.9, Docker 29.9 |
| Backend | Django 5.1 (Python 3.11) on **Daphne, one process** (as in `docker-compose.yml`), with `DEBUG=False` |
| Database and cache | PostgreSQL 16.15 (its default limit: **100 connections**), Redis 7.4 |

Everything runs in Docker on this one laptop, **k6 included**: the load and the server share the
same CPU, so the numbers are a little lower than on a server of its own.

## How it was measured

- **The tool:** [k6](https://k6.io) 0.54 (in Docker, nothing to install), with
  `backend/benchmarks/load_test_k6.js`. `backend/benchmarks/run_load_test.sh` does everything (see
  *Run it again* below).
- **The server:** a second backend like a real server (`DEBUG=False`) on port 8001, with the same
  database and Redis as the normal one. With `DEBUG=True` Django keeps every SQL query in memory, which
  is not a real server.
- **The data:** `python manage.py loadtest_data` makes 400 users (one login token each), a public room
  with 20 songs, a public playlist with 20 songs where every user is an editor, and (since 2026-11-17)
  a phone of the first user that every other user controls. The phone is online for the whole test: a
  real phone is heard every 20 seconds, k6 opens no WebSocket, and the backend only asks that it was
  heard in the last 70 seconds, so the test gives it a time in the future. It is all removed at the
  end (`--clean`, with the log rows of the test). The demo data is never touched.
- **One virtual user = one very busy person**, logged in with their own account. Again and again:
  1. *Music Track Vote:* reads the queue of the room, then votes for a song (a second vote on the same
     song takes it back, like in the app);
  2. *Music Playlist Editor:* reads the playlist, then moves a song to the top. When somebody moved a
     song first, the answer is **409** (the version changed): this is the normal answer of a shared
     editor, the app then loads the playlist again; it is **not** counted as an error;
  3. *Music Control Delegation* (added on 2026-11-17; not in the first test): reads the devices that
     friends gave to the user, then pauses or plays the music of the phone of the first user, who gave
     the **full control** to the 399 others (they are all their accepted friends). The answer must be
     **202** (sent to the phone): a 403, a 409 (phone not connected) or a 429 is an error here;
  4. waits 1 second.

  The first test (steps 1, 2 and 4) is **4 requests about every 1.5 seconds**; with the third service
  it is **6 requests**. Both are much more than a real person (see the last part).
- **The goal of a run** (as in the script since the start): 95% of the requests answered in less than
  **400 ms**, and less than **2%** errors. Each number of users runs for 30 seconds.

## The results, as the backend is today (Daphne, one process)

| Users at the same time | Requests/s | Median | 95% under | Errors | Backend CPU (peak) | Postgres CPU (peak) | Goal met |
|---|---|---|---|---|---|---|---|
| 10 | 22 | 201 ms | 326 ms | 0% | 134% | 75% | **yes** |
| 25 | 34 | 505 ms | 788 ms | 0% | 155% | 102% | no |
| 50 | 41 | 995 ms | 1.6 s | 0% | 177% | 107% | no |
| 100 | 42 | 2.2 s | 3.6 s | 0% | 185% | 125% | no |
| 200 | 55 | 3.0 s | 5.2 s | 16% | 163% | 117% | no |
| 400 | 51 | 6.3 s | 14.7 s | 52% | 205% | 119% | no |

(100% CPU = one CPU thread of the 16. "Median": half of the answers are faster.)

**As it is, the backend handles about 10 of these very busy users at the same time within the goal.**
More users do not give more requests per second (it stays near 40–55): they only wait longer.

## Why: the two limits

1. **One process does the work of every request, one after the other.** Django runs its normal (not
   async) views in a single thread under an ASGI server like Daphne, so the backend never uses much
   more than 2 of the 16 CPU threads, whatever the number of users. Alone, a request takes 20–35 ms (2
   to 8 small SQL queries, measured), so one process cannot answer more than about 40–55 per second.
2. **The database connections run out.** Django opens a new Postgres connection for each request.
   From 200 users Postgres answers *"sorry, too many clients already"* (its limit is 100 connections):
   **every error was this one** (330 of them in one more run of 200 users, made to read the log of
   the server). Keeping the connections open (`CONN_MAX_AGE`) did not help under Daphne: it made the
   errors come sooner (tried, not kept).

## What one change gives: 8 server processes (an experiment, not in the code)

The same test with the server **uvicorn with 8 worker processes** instead of Daphne (installed only
inside the throwaway test container; the code and `docker-compose.yml` did not change):

| Users at the same time | Requests/s | Median | 95% under | Errors | Backend CPU (peak) | Postgres CPU (peak) | Goal met |
|---|---|---|---|---|---|---|---|
| 25 | 71 | 80 ms | 193 ms | 0% | 276% | 169% | **yes** |
| 50 | 129 | 126 ms | 216 ms | 0% | 490% | 315% | **yes** |
| 100 | 203 | 235 ms | 428 ms | 0% | 722% | 423% | no (just) |
| 200 | 299 | 395 ms | 687 ms | 9% | 765% | 484% | no |
| 400 | 407 | 633 ms | 1.0 s | 57% | 873% | 504% | no |

**5 times more users within the goal (50), and 7 to 8 times more requests per second.** The errors from
200 users are still the 100 connections of Postgres: the next step is a connection pool (PgBouncer, or
the pool of Django 5.1 with the driver psycopg 3). Both changes are a decision of the team (D5 in
`plan.md`): they change how the backend runs, so the live room and the editor (WebSockets) must be
checked again after them.

## What it means in real people

A real person in the app does not ask every 1.5 seconds: the queue and the playlist come **by
themselves** through the WebSocket, and the app asks the backend when the person opens a page, votes
or moves a song. Counting **one request every 5 to 10 seconds** for a person who is really using the
app (an estimate, not a measure), one virtual user of this test is **about 10 to 20 real people**:

| | Very busy users (measured) | Real people at the same time (estimate) |
|---|---|---|
| Today (Daphne, one process) | 10 | about 100 to 200 |
| With 8 processes (measured experiment) | 50 | about 500 to 1,000 |

This fits the machine: a laptop, between *"dozens for a Raspberry"* and *"thousands for a low-end
server"* of the subject. To go further: more processes, a connection pool, and more backend containers
behind a proxy that share the same Postgres and Redis (`plan.md`, 2.8).

## The third service: Music Control Delegation (added on 2026-11-17)

**What the step asks of the backend.** `GET devices/shared-with-me/` (the friends of the user, then
their delegations and the owners: a few small SQL queries) and `POST devices/<id>/command/` (the device
the user may see, the scope that allows the action, then one message to Redis for the phone, no
WebSocket of the test is open). Unlike the other two services it has a limit on purpose: **60 commands
a minute for each user** (`device_command`, a 429 after that). The test sends one command per step,
less than one a second, so it stays under the limit; if a run shows 429 the throttle is the cause, not
the load.

**What was checked without running the load** (by tests, `apps/authentication/test_loadtest_data.py`):
the data makes the phone online, 3 users get the full control, a user of the test gets `200` from
`shared-with-me` and `202` from `command`, and `--clean` removes the phone, the delegations and the
friendships and nothing of the demo data.

**Not run yet.** The measure with the three services needs the Docker stack, k6 and a quiet machine
(about 4 minutes of full load); it was not done on the day the step was added. To do it:

```sh
make backend-up
backend/benchmarks/run_load_test.sh 10 25 50 100      # the three services (the default)
```

The script now runs on a Mac with Docker Desktop too (k6 reaches the backend by `host.docker.internal`,
and `docker compose` uses the project `musicroom` of the Makefile). The table that it prints has a
column *p95 delegation step*; paste it here with the machine that it printed. Expect *fewer* users
within the goal than in the table above: each step is now 6 requests instead of 4.

## What this test does not measure

- The **WebSockets** (the live updates): every user of a room keeps one open; this test measures the
  REST requests only.
- The **Deezer search** (it depends on Deezer) and the login (it is limited on purpose: "too many
  tries").
- A server of its own: here k6, the two backends, Postgres and Redis share one laptop.

## Run it again

```sh
make backend-up
backend/benchmarks/run_load_test.sh               # 10, 25, 50, 100, 200 and 400 users, 30 s each
backend/benchmarks/run_load_test.sh 50 100        # only these numbers of users
LOADTEST_SERVER="<command>" backend/benchmarks/run_load_test.sh   # try another server command
LOADTEST_SERVICES=vote,editor backend/benchmarks/run_load_test.sh # the first test (two services)
```

The table is printed at the end and written to `backend/benchmarks/results/summary.md` (with the
summary of k6, the CPU and memory samples and the log of the server for each run; the folder is not in
git because it holds login tokens while the test runs). The experiment above used
`LOADTEST_SERVER="pip install -q 'uvicorn[standard]==0.30.6' && uvicorn core.asgi:application --host 0.0.0.0 --port 8000 --workers 8 --log-level warning"`.
