"""
Turns the results of run_load_test.sh into one table (Markdown): for each number of users, the
requests per second, the times (median, 95th percentile), the errors, the conflicts of the
editor, and the most CPU and memory that the backend and Postgres used.

    python3 backend/benchmarks/summarize.py backend/benchmarks/results 10 25 50
"""
import json
import re
import sys
from pathlib import Path

#: The goal of the subject's test (see load_test_k6.js).
MAX_P95_MS = 400
MAX_ERRORS = 0.02


def peaks(path):
    """The highest CPU (%) of the test backend (with its memory then) and of Postgres."""
    backend_cpu = postgres_cpu = 0.0
    backend_mem = ''
    lines = path.read_text().splitlines() if path.exists() else []
    for line in lines:
        match = re.match(r'(\S+) ([\d.]+)% (\S+)', line)
        if not match:
            continue
        name, cpu, mem = match.group(1), float(match.group(2)), match.group(3)
        if name == 'musicroom_postgres':
            postgres_cpu = max(postgres_cpu, cpu)
        elif cpu >= backend_cpu:
            backend_cpu, backend_mem = cpu, mem
    return backend_cpu, backend_mem, postgres_cpu


def step(metrics, name):
    """The 95th percentile (ms) of one service step, or `-` when the run did not do that step."""
    value = metrics.get(name, {}).get('p(95)')
    return '-' if value is None else f'{value:.0f}'


def row(results, users):
    summary = json.loads((results / f'summary-{users}.json').read_text())
    metrics = summary['metrics']
    duration = metrics['http_req_duration']
    failed = metrics['http_req_failed']['value']
    conflicts = metrics.get('editor_conflicts', {}).get('value', 0)
    rps = metrics['http_reqs']['rate']
    steps = metrics['iterations']['count']
    # A step that the run did not use (SERVICES) has no number: "-".
    vote = step(metrics, 'service_track_vote_ms')
    editor = step(metrics, 'service_playlist_editor_ms')
    delegation = step(metrics, 'service_control_delegation_ms')
    backend_cpu, backend_mem, postgres_cpu = peaks(results / f'stats-{users}.txt')
    ok = duration['p(95)'] < MAX_P95_MS and failed < MAX_ERRORS
    return (
        f"| {users} | {rps:.0f} | {steps} | {duration['med']:.0f} | {duration['p(95)']:.0f} | "
        f"{vote} | {editor} | {delegation} | {failed * 100:.2f}% | {conflicts * 100:.0f}% | "
        f"{backend_cpu:.0f}% / {backend_mem} | {postgres_cpu:.0f}% | {'yes' if ok else '**no**'} |"
    )


def main():
    results = Path(sys.argv[1])
    print((results / 'machine.txt').read_text().strip())
    print()
    print('| Users | Requests/s | Steps | Median (ms) | p95 (ms) | p95 vote step (ms) | p95 editor step (ms) '
          '| p95 delegation step (ms) | Errors | Editor 409 | Backend CPU / memory (peak) '
          '| Postgres CPU (peak) | Goal met |')
    print('|---|---|---|---|---|---|---|---|---|---|---|---|---|')
    for users in sys.argv[2:]:
        if (results / f'summary-{users}.json').exists():
            print(row(results, users))
        else:
            print(f'| {users} | (no result: see k6-{users}.txt) ||||||||||||')


if __name__ == '__main__':
    main()
