"""Benchmark an isolated restored Odoo database using the Odoo Python runtime."""
import argparse
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
import csv
import json
import math
import os
from pathlib import Path
import socket
import statistics
import subprocess
import sys
import threading
import time

import psutil
import requests


ROUTES = ('home', 'shop/products', 'home/version')


def percentile(samples, fraction):
    return sorted(samples)[math.ceil(len(samples) * fraction) - 1] if samples else None


def measure(base, tokens, concurrency, authenticated, rounds, process):
    start_gate = threading.Barrier(concurrency + 1)

    def visitor(index):
        rows = []
        with requests.Session() as session:
            session.trust_env = False
            if authenticated:
                session.headers['Authorization'] = 'Bearer ' + tokens[index]
            start_gate.wait()
            for turn in range(rounds):
                route = ROUTES[(turn + index) % len(ROUTES)]
                start = time.perf_counter()
                try:
                    response = session.get(base + route, timeout=25)
                    outcome = 'ok' if response.ok and response.json().get('ok') else str(response.status_code)
                except (requests.RequestException, ValueError) as error:
                    outcome = type(error).__name__
                rows.append((route, outcome, round((time.perf_counter() - start) * 1000, 1)))
        return rows

    with ThreadPoolExecutor(concurrency) as pool:
        futures = [pool.submit(visitor, i) for i in range(concurrency)]
        cpu = sum(process.cpu_times()[:2])
        rss = process.memory_info().rss
        start = time.perf_counter()
        start_gate.wait()
        while not all(f.done() for f in futures):
            rss = max(rss, process.memory_info().rss)
            time.sleep(.05)
        elapsed = time.perf_counter() - start
        cpu_percent = 100 * (sum(process.cpu_times()[:2]) - cpu) / elapsed
    rows = [row for future in futures for row in future.result()]
    for route in ('ALL', *ROUTES):
        part = [r for r in rows if route == 'ALL' or r[0] == route]
        if not part:
            continue
        times = [r[2] for r in part if r[1] == 'ok']
        yield dict(route=route, requests=len(part), errors=len(part)-len(times),
                   error_types=json.dumps(Counter(r[1] for r in part if r[1] != 'ok')),
                   p50_ms=statistics.median(times) if times else None,
                   p95_ms=percentile(times, .95), p99_ms=percentile(times, .99),
                   success_rps=round(len(times)/elapsed, 2), cpu_core_pct=round(cpu_percent, 1),
                   peak_rss_mb=round(rss/1048576, 1))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--database', required=True)
    parser.add_argument('--config', required=True)
    parser.add_argument('--odoo-bin', required=True)
    parser.add_argument('--addons-path')
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--users', type=int, nargs='+', default=[10, 25, 50, 100])
    parser.add_argument('--warm-rounds', type=int, default=3)
    args = parser.parse_args()
    if not args.database.startswith(('icon_upgrade_', 'icon_release_', 'icon_bench_')):
        parser.error('Use an isolated test database.')
    options = ['-c', args.config, '-d', args.database, '--db-filter', '^' + args.database + '$',
               '--max-cron-threads', '0', '--logfile', str(args.output.with_suffix('.log'))]
    if args.addons_path:
        options += ['--addons-path', args.addons_path]
    env = dict(os.environ, STORAGE_BACKEND='file', R2_READ_FALLBACK='0')
    command = [sys.executable, args.odoo_bin]
    seed = f"""
assert env.cr.dbname == {args.database!r}
user = env['res.users'].search([('share', '=', True), ('group_ids', 'in', [env.ref('base.group_portal').id])], limit=1)
assert user, 'A seeded customer account is required'
import json
print(json.dumps([env['icon.mobile.token'].issue(user,'customer','load test','web') for _ in range({max(args.users)})]))
env.cr.commit()
"""
    result = subprocess.run(command + ['shell', '--no-http'] + options, env=env, input=seed,
                            capture_output=True, text=True, check=True)
    tokens = json.loads(result.stdout.strip().splitlines()[-1])
    with args.output.open('x', newline='', encoding='utf-8') as output:
        writer = None
        for concurrency in args.users:
            for authenticated in (False, True):
                with socket.socket() as probe:
                    probe.bind(('127.0.0.1', 0))
                    port = probe.getsockname()[1]
                server = subprocess.Popen(command + options + ['--http-interface', '127.0.0.1',
                                          '--http-port', str(port)], env=env)
                try:
                    for _ in range(300):
                        if server.poll() is not None:
                            raise RuntimeError('Odoo exited during startup')
                        try:
                            with socket.create_connection(('127.0.0.1', port), timeout=.3):
                                break
                        except OSError:
                            time.sleep(.1)
                    else:
                        raise RuntimeError('Odoo startup timed out')
                    for phase, rounds in [('cold', 1), ('warm', args.warm_rounds)]:
                        for metrics in measure(f'http://127.0.0.1:{port}/api/v1/', tokens, concurrency,
                                               authenticated, rounds, psutil.Process(server.pid)):
                            row = dict(users=concurrency, authenticated=authenticated, phase=phase, **metrics)
                            if writer is None:
                                writer = csv.DictWriter(output, fieldnames=list(row))
                                writer.writeheader()
                            writer.writerow(row)
                        output.flush()
                finally:
                    server.terminate()
                    server.wait(timeout=30)


if __name__ == '__main__':
    main()
