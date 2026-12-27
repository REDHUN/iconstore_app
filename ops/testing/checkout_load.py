"""Exercise normal COD orders, retries and finite serial stock on a fresh test DB."""
import argparse
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import secrets
import socket
import statistics
import subprocess
import sys
import threading
import time

import psutil
import requests

from store_load import percentile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--database', required=True)
    parser.add_argument('--config', required=True)
    parser.add_argument('--odoo-bin', required=True)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--users', nargs='+', type=int, default=[10, 25, 50, 100])
    args = parser.parse_args()
    if not args.database.startswith('icon_release_'):
        parser.error('Use a fresh isolated release-test database')
    prefix = 'checkout-test-' + secrets.token_hex(5)
    common = [sys.executable, args.odoo_bin]
    options = ['-c', args.config, '-d', args.database, '--db-filter', '^'+args.database+'$',
               '--max-cron-threads', '0', '--logfile', str(args.output.with_suffix('.log'))]
    testenv = dict(os.environ, STORAGE_BACKEND='file', R2_READ_FALLBACK='0')

    def shell(source):
        result = subprocess.run(common + ['shell', '--no-http'] + options, text=True,
                                input=f'assert env.cr.dbname == {args.database!r}\n'+source,
                                env=testenv, stdout=subprocess.PIPE, check=True)
        return json.loads(result.stdout.splitlines()[-1])

    fixtures = shell(f"""
import json
env = env(context={{**env.context, 'no_reset_password': True, 'tracking_disable': True}})
count = {max(args.users)}
users = env['res.users'].create([{{'name': 'Checkout test', 'login': '{prefix}-'+str(i),
    'group_ids': [(6,0,[env.ref('base.group_portal').id])]}} for i in range(count)])
tokens = [env['icon.mobile.token'].issue(u,'customer','checkout test','web') for u in users]
products = []
for size in {args.users!r}:
    tmpl = env['product.template'].create({{'name':'{prefix}-'+str(size), 'phone_type':'new',
        'sale_ok':True, 'is_published':True, 'list_price':100}})
    product = tmpl.product_variant_id
    for i in range(size//2):
        lot = env['stock.lot'].create({{'name': str(100000000000000 + product.id*1000+i),
            'product_id':product.id,'company_id':env.company.id}})
        env['stock.quant']._update_available_quantity(product,env.ref('stock.stock_location_stock'),1,lot_id=lot)
    products.append(product.id)
env.cr.commit()
print(json.dumps([tokens,products]))
""")
    tokens, products = fixtures
    with socket.socket() as probe:
        probe.bind(('127.0.0.1', 0))
        port = probe.getsockname()[1]
    server = subprocess.Popen(common + options + ['--http-interface', '127.0.0.1',
                              '--http-port', str(port)], env=testenv)
    base = f'http://127.0.0.1:{port}/api/v1/'
    try:
        for _ in range(90):
            try:
                if requests.get(base+'config', timeout=5).json().get('ok'):
                    break
            except requests.RequestException:
                time.sleep(1)
        else:
            raise RuntimeError('Test server did not become ready')
        with args.output.open('x', encoding='utf-8') as output:
            for n, product in zip(args.users, products):
                def submit(index):
                    # Two deliveries of each logical cart share an idempotency key.
                    # Half as many units as concurrent requests are on hand.
                    buyer = index // 2
                    body = dict(lines=[dict(product_id=product, qty=1)], payment_method='cod',
                                street='Test street', city='Kochi', zip='682001',
                                idempotency_key=f'{prefix}-{n}-{buyer}')
                    start = time.perf_counter()
                    try:
                        r = requests.post(base+'shop/orders', json=body, timeout=120,
                                          headers={'Authorization':'Bearer '+tokens[buyer]})
                        payload = r.json()
                        status = 'ok' if payload.get('ok') else payload.get('error',{}).get('code',str(r.status_code))
                        order = payload.get('data',{}).get('id')
                    except (requests.RequestException, ValueError) as exc:
                        status, order = type(exc).__name__, None
                    return status, order, (time.perf_counter()-start)*1000

                gate = threading.Barrier(n+1)
                def worker(index):
                    gate.wait()
                    return submit(index)
                process = psutil.Process(server.pid)
                with ThreadPoolExecutor(n) as pool:
                    jobs = [pool.submit(worker,i) for i in range(n)]
                    before = sum(process.cpu_times()[:2])
                    start = time.perf_counter()
                    gate.wait()
                    peak = 0
                    while not all(j.done() for j in jobs):
                        peak = max(peak, process.memory_info().rss)
                        time.sleep(.05)
                    elapsed = time.perf_counter()-start
                    results = [j.result() for j in jobs]
                ids = {r[1] for r in results if r[1]}
                durations = [r[2] for r in results]
                persisted = shell(f"""
import json
orders = env['sale.order'].search([('icon_checkout_key','=like','{prefix}-{n}-%')])
quants = env['stock.quant'].search([('product_id','=',{product}),('location_id.usage','=','internal')])
print(json.dumps(dict(orders=len(orders),unique_keys=len(set(orders.mapped('icon_checkout_key'))),
    confirmed=len(orders.filtered(lambda o:o.state=='sale')),
    on_hand=sum(quants.mapped('quantity')),reserved=sum(quants.mapped('reserved_quantity')),
    fully_assigned=len(orders.filtered(lambda o:o.picking_ids and all(p.state=='assigned' for p in o.picking_ids))))))
""")
                consistent = (persisted['orders'] == persisted['unique_keys'] == persisted['confirmed']
                              == persisted['fully_assigned'] == persisted['reserved'] == len(ids)
                              and persisted['orders'] <= persisted['on_hand'] and bool(ids))
                record = dict(users=n, outcomes=dict(Counter(r[0] for r in results)), **persisted,
                              distinct_returned_orders=len(ids), consistent=consistent,
                              p50_ms=statistics.median(durations),p95_ms=percentile(durations,.95),
                              p99_ms=percentile(durations,.99), requests_per_sec=n/elapsed,
                              cpu_core_pct=100*(sum(process.cpu_times()[:2])-before)/elapsed,
                              peak_rss_mb=peak/1048576)
                print(json.dumps(record),file=output,flush=True)
                print(json.dumps(record),flush=True)
    finally:
        server.terminate()
        server.wait(timeout=30)


if __name__ == '__main__':
    main()
