#!/usr/bin/env bash
set -euo pipefail

export PATH="/Applications/Docker.app/Contents/Resources/bin:/usr/local/bin:$PATH"

cd "$(dirname "$0")/../.."
LEVELS="${*:-10 25 50 100 200 400}"
USERS=400
RESULTS=backend/benchmarks/results
K6_IMAGE=grafana/k6:0.54.0
SERVER=musicroom_loadtest
SERVICES="${LOADTEST_SERVICES:-vote,editor,delegation}"
COMPOSE="docker compose -p musicroom"
if [ "$(uname)" = Darwin ]; then
  K6_NETWORK=""
  K6_TARGET=http://host.docker.internal:8001
else
  K6_NETWORK="--network host"
  K6_TARGET=http://localhost:8001
fi
mkdir -p "$RESULTS"
DATA="$(mktemp)"

cleanup() {
  docker logs "$SERVER" >"$RESULTS/server.log" 2>&1 || true
  docker stop "$SERVER" >/dev/null 2>&1 || true
  docker exec musicroom_backend python manage.py loadtest_data --clean >"$RESULTS/clean.json" || true
  rm -f "$DATA" "$RESULTS/data.json"
}
trap cleanup EXIT

echo "1. The data of the test ($USERS users)"
docker exec musicroom_backend python manage.py loadtest_data --users "$USERS" >"$DATA"
cp "$DATA" "$RESULTS/data.json"

echo "2. A backend like a real server (DEBUG=False) on port 8001"
$COMPOSE run -d --rm --name "$SERVER" -p 8001:8000 -e DEBUG=False -e "ALLOWED_HOSTS=*" \
  backend sh -c "${LOADTEST_SERVER:-daphne -b 0.0.0.0 -p 8000 core.asgi:application}" >/dev/null
for _ in $(seq 120); do
  code=$(curl -s -o /dev/null -w '%{http_code}' http://localhost:8001/api/auth/me/ || true)
  [ "$code" = "401" ] && break
  sleep 1
done
[ "$code" = "401" ] || { echo "The backend on port 8001 did not start."; exit 1; }

echo "3. k6"
if [ "$(uname)" = Darwin ]; then
  cpu="$(sysctl -n machdep.cpu.brand_string)"
  threads="$(sysctl -n hw.ncpu)"
  ram="$(( $(sysctl -n hw.memsize) / 1073741824 ))Gi"
else
  cpu="$(lscpu | sed -n 's/^Model name: *//p')"
  threads="$(nproc)"
  ram="$(free -h | awk '/^Mem:/ {print $2}')"
fi
{
  echo "Machine: $cpu, $threads threads, $ram RAM, $(uname -sr)"
  echo "Date: $(date -u +%Y-%m-%dT%H:%MZ)"
  echo "Services: $SERVICES"
} >"$RESULTS/machine.txt"
for users in $LEVELS; do
  echo "   $users users"
  stats="$RESULTS/stats-$users.txt"
  : >"$stats"
  ( while true; do
      docker stats --no-stream --format '{{.Name}} {{.CPUPerc}} {{.MemUsage}}' "$SERVER" musicroom_postgres >>"$stats" 2>/dev/null || true
      sleep 3
    done ) &
  sampler=$!
  docker run --rm $K6_NETWORK --user "$(id -u):$(id -g)" -v "$PWD/backend/benchmarks:/bench" \
    -e DATA_FILE=/bench/results/data.json -e TARGET_URL="$K6_TARGET" \
    -e VUS="$users" -e DURATION=30s -e SERVICES="$SERVICES" \
    "$K6_IMAGE" run --quiet --summary-export="/bench/results/summary-$users.json" /bench/load_test_k6.js \
    >"$RESULTS/k6-$users.txt" 2>&1 || true
  kill "$sampler" 2>/dev/null || true
  wait "$sampler" 2>/dev/null || true
done

echo "4. The summary"
python3 backend/benchmarks/summarize.py "$RESULTS" $LEVELS | tee "$RESULTS/summary.md"
