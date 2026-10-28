import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate, Trend } from 'k6/metrics';

/**
 * The load test of the subject (V.7, "Ramp-up"): how many people can use the two services of
 * Music Room at the same time (the app has Music Track Vote and Music Playlist Editor; the
 * subject asks for 2 of the 3).
 *
 * Each virtual user is one person with the app open, logged in with their own account. One
 * step of a person:
 *   1. Music Track Vote: reads the queue of the room, then votes for a song (a second vote on
 *      the same song takes it back, like in the app);
 *   2. Music Playlist Editor: reads the playlist, then moves a song to the top. When somebody
 *      else moved a song first the answer is 409 (the version changed): that is the normal
 *      answer of a shared editor (the app loads the playlist again), not an error;
 *   3. waits 1 second (the person looks at the screen).
 *
 * The data (the room, the playlist and one token per user) comes from
 * `python manage.py loadtest_data`, through DATA_FILE. Use backend/benchmarks/run_load_test.sh:
 * it makes the data, starts a backend like a real server (DEBUG=False), runs this script for
 * several numbers of users, and removes the data. The report is backend/benchmarks/REPORT.md.
 *
 * The goal of each run: 95% of the requests in less than 400 ms and less than 2% errors.
 */

const DATA = JSON.parse(open(__ENV.DATA_FILE || './data.json'));
const BASE_URL = __ENV.TARGET_URL || 'http://localhost:8000';

export const options = __ENV.VUS
  ? { vus: Number(__ENV.VUS), duration: __ENV.DURATION || '30s' }
  : {
      stages: [
        { duration: '20s', target: 25 },
        { duration: '40s', target: 100 },
        { duration: '1m', target: 200 },
        { duration: '20s', target: 0 },
      ],
    };
options.thresholds = {
  http_req_duration: ['p(95)<400'],
  http_req_failed: ['rate<0.02'],
};
options.summaryTrendStats = ['avg', 'med', 'p(90)', 'p(95)', 'p(99)', 'max'];

// A 409 of the editor is a normal answer (see above).
http.setResponseCallback(http.expectedStatuses(200, 409));

const voteTime = new Trend('service_track_vote_ms', true);
const editorTime = new Trend('service_playlist_editor_ms', true);
const conflicts = new Rate('editor_conflicts');

function headers(token) {
  return {
    'Content-Type': 'application/json',
    Authorization: `Bearer ${token}`,
    'x-client-platform': 'Android',
    'x-device-model': 'Pixel 8 K6 Benchmark Worker',
    'x-app-version': '1.0.0',
  };
}

export default function () {
  const token = DATA.tokens[(__VU - 1) % DATA.tokens.length];
  const params = { headers: headers(token) };

  // 1. Music Track Vote.
  const queue = http.get(`${BASE_URL}/api/events/${DATA.event_id}/queue/`, params);
  const song = DATA.track_ids[Math.floor(Math.random() * DATA.track_ids.length)];
  const vote = http.post(
    `${BASE_URL}/api/events/${DATA.event_id}/tracks/${song}/vote/`,
    JSON.stringify({ value: 1 }),
    params,
  );
  check(queue, { 'queue 200': (r) => r.status === 200 });
  check(vote, { 'vote 200': (r) => r.status === 200 });
  voteTime.add(queue.timings.duration + vote.timings.duration);

  // 2. Music Playlist Editor.
  const read = http.get(`${BASE_URL}/api/playlists/${DATA.playlist_id}/`, params);
  check(read, { 'playlist 200': (r) => r.status === 200 });
  let editor = read.timings.duration;
  if (read.status === 200) {
    const playlist = read.json();
    const tracks = playlist.tracks;
    if (tracks.length > 1) {
      const moved = tracks[1 + Math.floor(Math.random() * (tracks.length - 1))];
      const reorder = http.put(
        `${BASE_URL}/api/playlists/${DATA.playlist_id}/reorder/`,
        JSON.stringify({
          track_id: moved.id,
          prev_position: null,
          next_position: tracks[0].position,
          expected_version: playlist.version,
        }),
        params,
      );
      check(reorder, { 'reorder 200 or 409': (r) => r.status === 200 || r.status === 409 });
      conflicts.add(reorder.status === 409);
      editor += reorder.timings.duration;
    }
  }
  editorTime.add(editor);

  // 3. The person looks at the screen.
  sleep(1);
}
