# Load test report (subject V.7, "Ramp-up")

How many people can use Music Room at the same time? This report measures it for the two services of
the app, **Music Track Vote** and **Music Playlist Editor** (the subject asks for 2 of the 3), on the
real backend, and says where the limit comes from.

Measured on 2026-10-28 (mini phase 6.9).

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
  with 20 songs and a public playlist with 20 songs where every user is an editor. It is removed at
  the end (`--clean`, with the log rows of the test). The demo data is never touched.
- **One virtual user = one very busy person**, logged in with their own account. Again and again:
  1. *Music Track Vote:* reads the queue of the room, then votes for a song (a second vote on the same
     song takes it back, like in the app);
  2. *Music Playlist Editor:* reads the playlist, then moves a song to the top. When somebody moved a
     song first, the answer is **409** (the version changed): this is the normal answer of a shared
     editor, the app then loads the playlist again; it is **not** counted as an error;
  3. waits 1 second.

  That is **4 requests about every 1.5 seconds**: much more than a real person (see the last part).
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
```

The table is printed at the end and written to `backend/benchmarks/results/summary.md` (with the
summary of k6, the CPU and memory samples and the log of the server for each run; the folder is not in
git because it holds login tokens while the test runs). The experiment above used
`LOADTEST_SERVER="pip install -q 'uvicorn[standard]==0.30.6' && uvicorn core.asgi:application --host 0.0.0.0 --port 8000 --workers 8 --log-level warning"`.
