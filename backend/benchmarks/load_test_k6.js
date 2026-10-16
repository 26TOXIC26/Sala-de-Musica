import http from 'k6/http';
import { check, sleep } from 'k6';

/**
 * 42 Subject Requirement: Chapter V.7 Ramp-up
 * Evaluates maximum concurrent users and requests/second handling for:
 * - Public event queue queries (read intensive)
 * - Atomic vote transactions (write intensive)
 */

export const options = {
  stages: [
    { duration: '20s', target: 50 },   // Warm up to 50 users
    { duration: '40s', target: 200 },  // Ramp up to 200 concurrent users
    { duration: '1m',  target: 500 },  // Peak load: 500 concurrent users
    { duration: '20s', target: 0 },    // Cooldown
  ],
  thresholds: {
    http_req_duration: ['p(95)<400'], // 95% of requests must complete in under 400ms
    http_req_failed: ['rate<0.02'],   // Error rate under 2%
  },
};

const BASE_URL = __ENV.TARGET_URL || 'http://localhost:8000';
const TEST_JWT = __ENV.TEST_JWT || '';
const EVENT_ID = __ENV.EVENT_ID || '00000000-0000-0000-0000-000000000001';
const TRACK_ID = __ENV.TRACK_ID || '00000000-0000-0000-0000-000000000002';

export default function () {
  const headers = {
    'Content-Type': 'application/json',
    'x-client-platform': 'Android',
    'x-device-model': 'Pixel 8 K6 Benchmark Worker',
    'x-app-version': '1.0.0',
  };

  if (TEST_JWT) {
    headers['Authorization'] = `Bearer ${TEST_JWT}`;
  }

  // 1. Fetch live queue
  const resQueue = http.get(`${BASE_URL}/api/events/${EVENT_ID}/queue/`, { headers });
  check(resQueue, {
    'queue query status 200 or 404': (r) => r.status === 200 || r.status === 404,
  });

  // 2. Cast vote with coordinates
  const votePayload = JSON.stringify({
    value: 1,
    latitude: 48.8566,
    longitude: 2.3522,
  });

  const resVote = http.post(
    `${BASE_URL}/api/events/${EVENT_ID}/tracks/${TRACK_ID}/vote/`,
    votePayload,
    { headers }
  );

  check(resVote, {
    'vote response is handled': (r) => [200, 401, 403, 404].includes(r.status),
  });

  sleep(0.5);
}
