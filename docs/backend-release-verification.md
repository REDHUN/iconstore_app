# Backend release verification

## Recovery point

The pre-change Git checkpoint is `13342f8` on branch `Redhun`. The project backup is `D:\iCON_Backups\pre_api_performance_20261214_055151`. It includes the database dump, filestore, addons, Flutter source and restricted configuration. The backup utility recorded the preceding Git revision and the uncommitted changes. The checkpoint includes those application changes.

The backup verifier passed 18 checks, including a PostgreSQL restore, installed module counts, checksums and a sample of 400 attachment paths. The backup covers the local filestore. Independently retain the configured R2 bucket and object versions for remote-only attachments.

## Rollback

1. Create a checkout of the checkpoint with `git worktree add --detach ../icon-pre-performance 13342f8`.
2. Restore the backup to a separate database and filestore using `ops/Restore-IconProject.ps1` with the backup directory and a new target database name. Review its planned operations before switching traffic.
3. Start the checkpoint Odoo code on a separate loopback port bound to the restored database. Verify Home, login, checkout, attachments and admin assets.
4. For a deployment rollback, stop incoming writes and reconcile transactions created since the backup before switching traffic. The local test restore can be discarded independently of production.

## Installation and upgrade

The test install explicitly selected all ten project addons. The upgrade used a separate restored copy of the existing database. Before and after updating all ten addons, counts and hashes of business rows matched in `sale_order`, `sale_order_line`, `stock_quant`, `stock_move`, `res_partner`, `product_template`, `product_product`, `icon_device_model`, `icon_buyback_order`, `icon_repair_booking`, `icon_marketplace_listing` and `icon_home_layout_version`. Hashes excluded the two audit fields `write_date` and `write_uid`.

A second restore and upgrade, including the final checkout schema, matched all 12 tables on their pre-upgrade columns. The order-key uniqueness constraint permits null keys on existing orders. The manifest audit checked all ten addons for forward XML references and references to undeclared project dependencies.

## Implementation

| Files | Changes |
|---|---|
| `icon_base/__manifest__.py` | Loads the variant action before the device-model form references it. |
| `icon_admin/static/tests/tours/icon_admin_tour.js`, `tests/test_icon_admin_ui.py`, `tests/test_icon_admin_dashboard.py` | Uses the intended “Variants & Buyback Prices” label in both navigation assertions. Creates a nonempty drill-down target on fresh databases and measures query growth between two populated datasets. |
| `icon_home_builder/controllers/home_api.py` | Looks up the published layout and active version together. Checks the platform-specific result before the all-platform fallback. Reuses validation of the exact published snapshot text on version polls. Enriches the product page once. |
| `icon_home_builder/models/home_serializer.py`, `tests/test_home_builder_regressions.py` | Prefetches linked records in groups, materializes each distinct product card once per snapshot request, and keeps promotion labels and ranks specific to their placements. Groups battery health by variant. Reads current stock in bulk through Odoo's on-hand quantity API with ORM fallback for scoped stock and manufacturing kits. |
| `icon_mobile_api/controllers/customer.py`, `controllers/base.py`, `models/icon_exchange.py`, `tests/test_phone_store.py` | Uses batch page serialization. Groups requested quantities for validation, checks unreserved stock, confirms app orders only when their stock moves can be assigned, and lets Odoo retry transactional conflicts during checkout. A partner-scoped unique key makes repeated submissions return the same order. Changed payloads with the same key receive HTTP 409. |
| `icon_customer/lib/state/cart_state.dart`, `lib/screens/checkout/checkout_view_model.dart` | Reuses the same optional checkout key for the same in-memory cart and address on retry. Clearing the cart starts a new checkout. |
| `Start-IconNative.ps1`, `docker-compose.yml` | Sets a configurable default of ten active HTTP threads in Odoo's threaded server. |
| `ops/testing/store_load.py`, `ops/testing/checkout_load.py` | Repeatable read and reservation benchmarks with latency, throughput and Odoo process resource measurements. |

The version validator caches only successful JSON validation, keyed by the snapshot contents. Each call still reads the current publication from the database. Prices, stock, discounts and product visibility are read inside each request. No shared customer response cache or speculative catalog indexes were introduced. The added database constraint enforces checkout uniqueness.

## Benchmark method

Use the Python runtime bundled with Odoo and a restored test database. The read harness uses standard HTTP sessions, a synchronized start and a mix of Home, Products and Home Version requests. Each authenticated virtual user has a separate bearer session issued to the same seeded portal account. “Cold” means the first wave against a new Odoo process; PostgreSQL and operating-system caches may already be warm. Each warm user then makes three requests. The single-user comparison uses 21 warm requests, seven for each endpoint.

The checkout harness uses separate test buyers, serial-numbered stock and COD. Each pair submits the same logical checkout simultaneously. After each stage the harness reads committed orders, unique keys, pickings and reserved quants directly from the isolated database. Online orders continue to be quotations pending payment. Real gateway capture and refund were outside this local load test. The idempotency guarantee applies to clients that supply a stable key, including the updated Flutter client; an older client's identical unkeyed submissions are indistinguishable from two intentional orders.

Read latency percentiles cover successful responses. Failed requests are counted separately. Checkout percentiles cover all attempts. Throughput is measured over the entire stage. CPU percentages measure the Odoo process with 100% equal to one logical core. Memory is peak sampled Odoo resident memory; database, client and operating-system usage are excluded. Tail percentiles from small bursts are approximate.

```powershell
$py = 'C:/Program Files/Odoo 19.0.20261203/python/python.exe'
$odoo = 'C:/Program Files/Odoo 19.0.20261203/server/odoo-bin'
$env:ODOO_MAX_HTTP_THREADS = '10'
& $py ops/testing/store_load.py --database icon_upgrade_a5ab2bf2 --config .local-native/odoo.conf --odoo-bin $odoo --output "$env:TEMP/read-repeat.csv" --users 10 25 50 100
& $py ops/testing/checkout_load.py --database icon_release_a5ab2bf2 --config .local-native/odoo.conf --odoo-bin $odoo --output "$env:TEMP/checkout-repeat.jsonl"
```

Use new output filenames for each run. The read harness creates test sessions. The checkout harness creates synthetic users, orders, serialized units and reservations. Run both only on disposable databases.

## Measured results

All ten addons installed from scratch. All 203 existing tests passed, including the entire admin workspace tour and the cross-application tour. A second complete run passed 205 tests after adding two regressions. All 295 customer Flutter tests passed. The HTTP harness exercised 56 customer/staff/public checks without unexpected results. All 20 baseline JSON fingerprints matched after removing the time-of-response field.

### Single-user warm HTTP requests

The figures below use the same seeded restore, seven successful requests per endpoint and role, before and after changes. Query counts are Odoo request-log medians. HTTP wall time includes framework and transport costs. Runs took place at different times.

| Route | Caller | SQL before → after | P50 before → after (ms) |
|---|---|---:|---:|
| home | guest | 164 → 79 | 376 → 234 |
| shop/products | guest | 64 → 21 | 228 → 174 |
| home/version | guest | 5 → 3 | 99 → 123 |
| home | customer | 166 → 82 | 440 → 256 |
| shop/products | customer | 66 → 24 | 240 → 176 |
| home/version | customer | 8 → 6 | 112 → 126 |

### Concurrent reads with ten Odoo HTTP threads

| Users | Caller | Phase | Errors / requests | P50 / P95 / P99 (ms) | Success/s | CPU % | RSS MiB |
|---:|---|---|---:|---:|---:|---:|---:|
| 10 | guest | cold | 0/10 | 5714 / 5896 / 5896 | 1.69 | 86.8 | 166.2 |
| 10 | guest | warm | 0/30 | 922 / 1457 / 1458 | 10.8 | 72.6 | 174.6 |
| 10 | customer | cold | 0/10 | 5468 / 5794 / 5794 | 1.72 | 86.7 | 174.5 |
| 10 | customer | warm | 0/30 | 691 / 1046 / 1295 | 12.93 | 59.9 | 168.8 |
| 25 | guest | cold | 0/25 | 4932 / 5688 / 5725 | 4.34 | 75.3 | 168.1 |
| 25 | guest | warm | 0/75 | 1530 / 1930 / 2090 | 15.34 | 58.2 | 179.6 |
| 25 | customer | cold | 0/25 | 4534 / 4981 / 4984 | 4.96 | 82.8 | 177.1 |
| 25 | customer | warm | 0/75 | 1555 / 1990 / 2002 | 14.87 | 56.1 | 179.3 |
| 50 | guest | cold | 0/50 | 8305 / 9994 / 10083 | 4.93 | 91.9 | 182.1 |
| 50 | guest | warm | 0/150 | 3936 / 4414 / 4699 | 11.8 | 82.0 | 190.2 |
| 50 | customer | cold | 0/50 | 8958 / 10600 / 10673 | 4.65 | 92.7 | 189.1 |
| 50 | customer | warm | 0/150 | 4055 / 4449 / 4686 | 11.93 | 83.4 | 183.4 |
| 100 | guest | cold | 0/100 | 10584 / 13862 / 14000 | 7.1 | 91.6 | 179.5 |
| 100 | guest | warm | 0/300 | 7547 / 8293 / 8461 | 12.62 | 87.1 | 192.6 |
| 100 | customer | cold | 0/100 | 10561 / 13903 / 14171 | 7.02 | 88.4 | 179.6 |
| 100 | customer | warm | 0/300 | 8083 / 8996 / 9208 | 11.93 | 83.6 | 192.1 |

### Concurrent checkout and stock reservation

| Users | Outcomes | Orders / reserved units / units available | P50 / P95 / P99 (ms) | Attempts/s | CPU % | RSS MiB |
|---:|---|---:|---:|---:|---:|---:|
| 10 | ok 10 | 5 / 5 / 5 | 5925 / 7722 / 7722 | 1.29 | 30.9 | 177.3 |
| 25 | ok 24, out_of_stock 1 | 12 / 12 / 12 | 8050 / 12402 / 13357 | 1.87 | 38.9 | 175.5 |
| 50 | ok 50 | 25 / 25 / 25 | 16604 / 22142 / 23329 | 2.14 | 45.5 | 195.9 |
| 100 | ok 100 | 50 / 50 / 50 | 26700 / 33089 / 34577 | 2.79 | 36.2 | 199.4 |

## Deployment and remaining bottlenecks

All 1,480 capped read requests succeeded. At 100 authenticated users the warm read P95 was 9.0 seconds. Across 185 checkout attempts the database contained 92 distinct confirmed orders with 92 assigned units. One request received the expected out-of-stock response. At 50 users checkout P95 was 22.1 seconds; at 100 it was 33.1 seconds, beyond the Flutter client's 25-second timeout. The checkout harness allowed 120 seconds so that it could reconcile acknowledged orders with committed stock. Treat 100 concurrent checkouts as exceeding this host's interactive capacity.

The guest version endpoint met the three-query target. Home and Products remained above their SQL targets, and all three endpoints exceeded the requested single-user latency targets. Home and Products medians improved; the version endpoint used fewer queries but its observed median was higher. Validate wall-clock latency on the production-like host before setting a release SLO.

Upgrade the custom addons before releasing the Flutter client so the order-key columns and uniqueness constraint exist. During a maintenance window, take a fresh database and attachment backup, upgrade on a staging restore, and run the customer/staff harness with test payment and SMS settings. Verify receipt, cancellation and refund handling in the payment provider sandbox before production rollout. Warm each serving process with Home and Products before admitting customer traffic.

Without an HTTP thread limit, the local 64-connection Odoo pool filled during the 100-user bursts. Increasing PostgreSQL connections alone would not address the observed queueing. Validate the thread limit on the deployment host and size the combined Odoo worker pools, PostgreSQL budget and reverse-proxy queues together. Monitor pool errors, P95 checkout latency and reservation retries. Production worker-mode capacity requires its own test.

Home still resolves live sections, collections and inventory per request. Profile these on the production catalog before adding persistent response caches. Online payment capture, remote R2 performance, long-duration soak tests and multiple Odoo hosts were outside this run.

Full aggregate measurements: [single-user results](backend-benchmarks/api-single.csv), [read matrix](backend-benchmarks/api-load.csv), [uncapped read matrix](backend-benchmarks/api-uncapped.csv), [checkout results](backend-benchmarks/checkout-load.jsonl), [uncapped checkout](backend-benchmarks/checkout-uncapped.jsonl).
