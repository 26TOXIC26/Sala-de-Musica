import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate, Trend } from 'k6/metrics';

const DATA = JSON.parse(open(__ENV.DATA_FILE || './data.json'));
const BASE_URL = __ENV.TARGET_URL || 'http://localhost:8000';
const SERVICES = (__ENV.SERVICES || 'vote,editor,delegation').split(',').map((name) => name.trim());
const uses = (name) => SERVICES.includes(name);

if (uses('delegation') && !DATA.device_id) {
  throw new Error('The data has no device_id: make it again with `loadtest_data` (or use SERVICES=vote,editor).');
}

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

http.setResponseCallback(http.expectedStatuses(200, 409));

const voteTime = new Trend('service_track_vote_ms', true);
const editorTime = new Trend('service_playlist_editor_ms', true);
const delegationTime = new Trend('service_control_delegation_ms', true);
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

  if (uses('vote')) {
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
  }

  if (uses('editor')) {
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
  }

  if (uses('delegation')) {
    const shared = http.get(`${BASE_URL}/api/devices/shared-with-me/`, params);
    check(shared, { 'shared devices 200': (r) => r.status === 200 });
    const command = http.post(
      `${BASE_URL}/api/devices/${DATA.device_id}/command/`,
      JSON.stringify({ action: __ITER % 2 === 0 ? 'pause' : 'play' }),
      { headers: params.headers, responseCallback: http.expectedStatuses(202) },
    );
    check(command, { 'command 202': (r) => r.status === 202 });
    delegationTime.add(shared.timings.duration + command.timings.duration);
  }

  sleep(1);
}
