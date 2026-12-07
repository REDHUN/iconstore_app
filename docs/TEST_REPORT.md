# Test report

Audience: whoever signs off on this change.

Everything below was executed. Where something was not run, it is listed in
section 9 as untested rather than described as passing.

Environment: Odoo 19.0 Community (19.0.20261203), PostgreSQL 18.4 on port 55440,
Windows 11, Flutter on the repository's existing toolchain.

All Odoo testing ran against **`icon_admin_test`**, a database restored from the
verified backup. The live database `icon_native_dev` was not modified by any
test; section 6 records the one unintended write that did reach it and what it
was.

## 1. Backup and recovery

`ops/Verify-IconBackup.ps1` was run against two backups. Each run performs 18
checks: manifest readable, dump present, SHA-256 checksums, `pg_restore -l`
table of contents, filestore file count, the addon / Flutter / configuration /
startup-script / module-list copies, a real restore into an isolated database,
a record-count comparison against the manifest, and a 400-attachment sample
checked against the filestore copy. The isolated database is dropped afterwards.

| Backup | Result |
| --- | --- |
| `pre_admin_upgrade_20261206_152526` (Phase 0) | **18/18 passed** |
| `pre_icon_admin_install_20261206_155912` (pre-install) | **18/18 passed** |

Latest run, abbreviated:

```
PASS  manifest readable - database icon_native_dev, created 2026-12-06T10:29:12Z
PASS  checksum database.dump
PASS  dump table of contents - 12286 entries
PASS  filestore file count - 5200 files
PASS  isolated restore - pg_restore reported no errors
PASS  restored res_users - 12
PASS  restored res_partner - 18
PASS  restored ir_attachment - 13545
PASS  restored installed modules - 105 modules
PASS  filestore consistency - 400 attachments sampled, all present
Verification passed: 18 checks.
```

The restored copy was also booted with Odoo (105 modules, 0 errors), so the
dump and the filestore were proven to work together, not merely to exist.

## 2. Administration, security and dashboard tests

```powershell
$env:PYTHONPATH = "<scratch>\pylibs"   # websocket-client, needed for the browser tests
& "$odoo\python\python.exe" "$odoo\server\odoo-bin" -c .local-native\odoo.conf `
   -d icon_admin_test --db_port 55440 --db-filter="^icon_admin_test$" `
   --http-port 8096 --stop-after-init -u icon_admin --test-enable `
   --test-tags /icon_admin --logfile run.log
```

**Result: `0 failed, 0 error(s) of 48 tests`.**

| File | Tests | What it covers |
| --- | --- | --- |
| `test_icon_admin_security.py` | 28 | roles, access rights, record rules, privilege escalation, application hiding, the landing page |
| `test_icon_admin_dashboard.py` | 18 | figure correctness, the financial definitions, every action link, query count |
| `test_icon_admin_ui.py` | 2 | the two browser tours in section 4 |

### Security tests of note

* The business administrator does not have `base.group_system`, and cannot read
  `ir.model.access`, `ir.rule`, `res.groups`, `ir.module.module`, `ir.cron` or
  `ir.config_parameter`.
* It cannot grant `base.group_system` to itself or to anyone else — attempted
  through `(4, id)`, through `(6, 0, ids)`, through `all_group_ids`, through a
  wrapper group that implies it, and at `create` time. Each is refused with
  `AccessError`.
* It **can** still create staff accounts and set their iCON roles, which is the
  job. `base.group_no_one` is not treated as an escalation, and a test pins that
  so the guard cannot regress into blocking ordinary staff management.
* The system administrator keeps technical access, gains the workspace, can
  still grant any group, and can still read other system administrators' user
  records.
* Applications are hidden for the business administrator while another user's
  menus are unchanged, asserted by loading both users' menus in one test.
* Plain staff can read only flagged or closed marketplace conversations;
  moderators can read all.
* The dashboard raises `AccessError` for an employee outside the shop team.

Access was exercised through the ORM as the restricted user, which is the path a
direct URL, an RPC call and a hand-made request all take.

### Dashboard tests of note

* A **quoted** buyback price is not counted as an expense; a **paid** one is.
* A collected device is reported as "awaiting payout", not as an expense.
* A **quotation** is not counted as revenue; a **confirmed** order is.
* Every card, money tile and pending row points at an action that resolves.
* Counts equal `search_count` on the same domain.
* The period filter includes and excludes correctly; the store filter narrows.
* Status charts use the model's own labels, and no zero-value slice is drawn.
* `test_the_dashboard_does_not_scale_with_the_data` adds 25 sell requests and
  asserts the query count is unchanged — the N+1 guarantee.

## 3. Mobile API regression

The requirement was that the existing Flutter customer and staff functionality
keeps working and that no endpoint or response structure changes. That was
tested by comparison rather than by inspection.

Two databases were prepared from the same snapshot:

* `icon_admin_test` — with `icon_admin` installed;
* `icon_api_baseline` — the same data with `icon_admin` uninstalled.

A harness then drove **56 endpoint calls** over real HTTP against each, and
recorded the status code and the full response *structure* (every key, nested,
with values replaced by their type) for each call. The two recordings were
diffed.

```
endpoints baseline / with admin: 56 / 56
same endpoint set: True
endpoints whose status or response structure differs: 0
```

What the 56 calls include:

* every public endpoint: `/config`, `/brands`, `/models`, `/models/<id>`,
  `/stores`, `/home`, `/shop/home`, `/shop/banners`, `/shop/categories`,
  `/shop/products`, `/repair/issues`, `/repair/series`, `/repair/prices`,
  `/sell/questions`, `/sell/quote`, `/market/listings`,
  `/market/listings/<id>`, `/market/places`;
* a **full customer login**: `/auth/otp/request` → `/auth/otp/verify` → a
  Bearer token → `/me`, `/session`, `/notifications`, `/sell/requests`,
  `/repair/bookings`, `/shop/orders`, `/market/my-listings`, `/market/saved`,
  `/market/threads`, `/market/threads/unread`, `/devices`,
  `/market/listings/<id>/save`, `/auth/logout`;
* a **full staff login**: `/staff/login` → `/staff/me`, `/staff/jobs`,
  `/staff/jobs?scope=unassigned`, `/staff/pickups/<id>`, `/auth/logout`;
* the refusals, which are part of the contract too: no token → 401, a bad token
  → 401, a customer token on a staff route → 401, a staff token on a customer
  route → 401, a wrong OTP → 400, a wrong staff password → 401, an unknown
  device model → 404, a token after logout → 401.

Every call returned the expected status on both databases, with zero structural
differences — the two recordings are byte-identical.

The harness and both recordings are committed under `ops/testing/`, with a
README explaining how to re-run the comparison. The recordings hold structures
only, never values, so they carry no customer data and no tokens.

## 4. User interface

Two tours run in **real headless Chrome** through Odoo's `HttpCase`, against the
real database and the compiled asset bundles.

`icon_admin_workspace` — 18 steps, as the business administrator:

1. logging in lands on the iCON dashboard, not on Discuss;
2. the dashboard shows figures, no error state, every card value is a number,
   the money tiles are present, and "Needs attention" shows rows or an explicit
   empty state;
3. `aria-pressed` on the date range buttons reads `"true"` / `"false"`;
4. the content background is exactly `rgb(255, 255, 255)` and no sidebar label
   is cut off (measured as `scrollWidth <= clientWidth`);
5. every chart canvas has a non-zero size, so Chart.js actually drew;
6. clicking a group opens its submenu and reports `aria-expanded="true"`, while
   a closed group reports `"false"`;
7. opening a screen from the sidebar loads the native list view with its
   breadcrumb, search view and control panel, and no status label is truncated;
8. the sidebar marks the open screen with `aria-current="page"`;
9. collapsing settles the rail below half width, drops the labels, keeps the
   icons, and the content offset follows the rail to within 2px;
10. expanding restores the labels;
11. the browser **back** button returns to the dashboard;
12. clicking a count card opens a real view with a breadcrumb and a search
    facet, proving the filter was applied.

`icon_admin_does_not_leak` — as the system administrator, opens Settings and
asserts that the iCON sidebar is absent, that the body does not carry
`o_icon_admin_active`, and that the content is not shifted. This is the test
behind the claim that unrelated applications are untouched.

Both tours report `tour succeeded`.

### Two real defects these tests found

* **`aria-expanded` and `aria-pressed` were empty.** OWL turns a boolean
  `t-att-` value into an HTML boolean attribute, so `aria-expanded="true"`
  rendered as `aria-expanded=""`, which assistive technology does not announce
  as expanded. Fixed by emitting the strings, with the reason recorded in the
  template.
* **A `sudo()` on a user-visible figure.** The customer history counts on a
  contact were read with `sudo()`, so they could exceed what the button beside
  them opens. Removed; the counts now use the caller's own rights and fall back
  to zero for a user who cannot read the model, with two tests added.

## 5. Flutter regression

```
flutter test
```

**Result: 165 test cases, 0 failures.** Counted from `flutter test
--reporter json`, which is the only output that gives a reliable total: an
earlier entry in this report said 109, read off a truncated console counter.
The count was wrong; the suites were green then as they are now.

The suites cover `design_system_test.dart` (layouts at every size, scaled text)
and `ui_smoke_test.dart` (shop, product, repair, post-ad, marketplace tabs,
loading states, and both navigation layouts).

`flutter analyze` reports three pre-existing `curly_braces_in_flow_control_structures`
infos in test files and nothing else.

### One Flutter change, asked for directly

The customer app's one-bar layout now also shows the segmented service switcher
above Store, Market and Repair, so both ways of changing service are available
at once rather than one replacing the other. It reuses the existing
`IconServiceSwitcher` and `ServiceBar` widgets in the same places the classic
layout puts them — inside Store's collapsing header, and as a fixed bar above
the other two — and both controls drive the same `setSection`, so they cannot
disagree about which service is current. Sell and Account get no switcher,
because they are not services.

One test was added, `one bar keeps the service switcher on the three services`,
which asserts exactly one switcher on each service, none on Sell or Account, and
that switching from the top control moves the screen while the bottom bar stays
whole.

Apart from that, no Flutter source file was modified by this work.

## 6. One unintended write to the live database

Honest record of a mistake. On the first attempt to run the browser tests, the
test server inherited `dbfilter = ^icon_native_dev$` from `odoo.conf`, so the
browser's HTTP requests resolved to the **live** database instead of the test
copy. The tours failed (the module is not installed there) and the run was
repeated with `--db-filter="^icon_admin_test$"`.

What reached `icon_native_dev`: **three `ir_attachment` rows holding generated
web asset bundles**, and nothing else. Verified afterwards:

* `icon_admin` has no `ir_module_module` row in the live database — it was never
  installed there;
* the only attachments created that day have `res_model = 'ir.ui.view'`, which
  is how Odoo stores compiled asset bundles;
* record counts are unchanged: 12 users, 18 partners, 8 buyback orders, 19
  marketplace listings.

Asset bundles are a regenerable cache; Odoo rebuilds them on demand. No business
data was read into, written to, or removed from the live database. The pre-install
backup predates this and verified cleanly afterwards.

## 7. Live deployment — performed and verified

`icon_admin` was installed on `icon_native_dev` on 2026-12-06 after explicit
approval, following `docs/DATABASE_MIGRATION.md`.

| Step | Result |
| --- | --- |
| Fresh backup `pre_live_admin_install_20261206_165318` | taken, 162.3 MB |
| Backup verified | **18/18 checks passed**, counts matching live |
| Live Odoo stopped before the install | yes |
| `-i icon_admin` | 106 modules loaded, **0 errors** |
| `-u icon_admin` (label fix) | 106 modules loaded, **0 errors** |
| Business data counts, before vs after | **identical** |
| `icon_admin` module row | `state = installed`, `demo = false`, 175 XML IDs |

Business data counts, unchanged across the install:

```
res_users=12 res_partner=18 buyback=8 repair=5 listings=19
threads=2 messages=5 sale_order=3 stock_lot=126 device_model=2484
```

Verified on the live database afterwards:

* The Business Administrator group exists; `base.group_system` implies it, and
  it does **not** imply `base.group_system` — the escalation direction is right.
* The system administrator still has read and write on `ir.module.module`,
  `ir.model.access`, `ir.rule`, `res.groups`, `ir.config_parameter` and
  `ir.cron`, and its home action was not changed.
* All 60 iCON Store menu items resolve, and the dashboard action exists.
* All 8 record rules are present.
* The dashboard returns real figures from live data, and the "needs attention"
  list names 8 genuine outstanding items.
* Public API: 14 endpoints return `200` with `ok: true`; `/me`,
  `/sell/requests` and `/staff/jobs` correctly return `401` without a token.
* **A full customer login on live**: OTP request → verify → `/me`, `/session`,
  `/sell/requests`, `/repair/bookings`, `/shop/orders`, `/market/my-listings`,
  `/market/threads` all `200` → logout → `401`. No SMS was sent
  (`sms_provider = test`), and the session row the check created was removed by
  the logout: zero rows and zero unused OTPs remain.
* The staff auth path rejects a wrong password with `401` and an empty body with
  `400`.
* `/web/login` returns `200` and `/odoo` redirects as normal.

The live Odoo server was restarted with the project's usual command line and is
serving.

### A warning the install surfaced, and fixed

The first install logged four `Two fields ... have the same label` warnings: the
customer-history one2many fields and their count fields shared labels on
`res.partner`. Harmless at runtime, but it warns on every registry load and
makes an export column chooser ambiguous. The count fields were relabelled
("Sell Request Count" and so on; the form buttons still read "Sell Requests"
because the view sets its own label), the suite was re-run — 48 tests, 0 failed,
0 warnings — and live was upgraded.

## 8. Attachment storage (`icon_storage`)

Run on **2026-12-07** against `icon_storage_test`, a database created from
scratch for the purpose on the project PostgreSQL cluster (port 55440) with a
scratch `data_dir`. The live database `icon_native_dev` was not touched, and
neither was the live filestore.

```
odoo-bin -c <scratch>/odoo-test.conf -d icon_storage_test -i icon_storage     --without-demo=all --test-enable --test-tags /icon_storage --stop-after-init
```

**Result: 82 tests, 0 failed, 0 errors**, exit code 0. Re-run after the first
contact with real Cloudflare R2 (see below).

| Area | Tests | What is asserted |
| --- | --- | --- |
| SigV4 signing | 13 | The canonical request matches AWS's documented `get-vanilla` example byte for byte, and the derived signature matches its published value. Header folding and sorting, query encoding, path-style object URIs with encoded segments, presigned URL parameters, and that an unconfigured client is refused at construction. |
| Request transport | 13 | A signed PUT goes to the right URL with the right body hash and an `Authorization` header of the right shape; **every header that is signed is actually sent**; a bodyless request signs the empty-payload hash; a listing signs and sends its query and parses the result; 404 means not-found rather than failure; deleting something already gone is success; a signature rejection is diagnosed; 5xx and connection failures are retried, 4xx is not. |
| Writes | 4 | The object lands in the bucket under the attachment's own `store_fname`; the key prefix never enters `store_fname`; identical content is uploaded once; an upload that cannot reach R2 falls back to local disk instead of losing the bytes. |
| Reads | 4 | Bytes come back from the bucket; fall-through to local disk after switching to R2; fall-through to the bucket after rolling back to local; the opt-in local read cache. |
| Delivery (unit) | 6 | The signed redirect carries a non-zero size (a zero would make `ir.binary` substitute the placeholder image and hide every image); a redirect is cached for less than its signature's lifetime and never as a 301; the public mode points at the custom domain; non-images stream instead of redirecting; proxy mode streams the bytes; an object missing from the bucket is never redirected to. |
| Deletion and cleanup | 4 | Deleting queues the key instead of removing the object; the 24-hour grace period is respected; an unreferenced object is removed; an object a second attachment shares is kept, and that attachment still reads. |
| Delivery (real HTTP) | 4 | Through Odoo's own `/web/image/<id>` route, the one the Flutter apps call: proxy delivery returns 200 and the exact bytes with nothing on local disk; public and signed delivery each return **302** (not 301) with the expected `Location` and a `Cache-Control` max-age; and an image still on local disk is served from there after the backend is switched to R2. |
| Settings | 5 | R2 cannot be selected before it is configured; saving without retyping the secret does not blank it; environment values win over the database; `STORAGE_BACKEND` fixes the backend and the page refuses to fight it; an unknown value in it is ignored. |
| Migration | 18 | Every object is uploaded once; distinct names are walked so shared content is copied once; a second run uploads nothing; batching respects its size and the cursor only moves forward; finishing switches the cron off; a dry run writes nothing; corrupted bytes, a missing local file and a short upload are each refused and recorded per object; one bad object does not stop the batch; failures can be retried; the reverse direction restores the filestore; tampered bytes never reach the filestore; the backend switch is refused while failures remain and allowed when none do; reclaiming disk is never done automatically; progress is reported. |

Three problems were found and fixed during this run. All three were in the test
setup, not in the addon:

* Assertions that assumed the database held only the test's own attachments. A
  real database holds its own (asset bundles, for one), so every count is now
  scoped to the test's own object names.
* Tests sharing identical bytes. The filestore is a real directory and does not
  roll back with the transaction, so identical content meant one test saw
  another's file on disk. Payloads are now per-test, and the HTTP tests, which
  deliberately share one image, clear any leftover copy first.
* The `HttpCase` requests were answered by **a different Odoo**. Port 8069 was
  already held by the `odoo-server-19.0` Windows service, so `url_open` reached
  that server, which does not have the test database, and every request came
  back 404. The test configuration now binds `http_port = 8169`. Worth knowing
  before running any `HttpCase` on this machine.

## 9. Not tested

* **Visual review on physical tablet hardware.** The tablet layout is exercised
  at the CSS breakpoint by the stylesheet and the overlay markup, but no run on a
  real device was done. The browser tours run at the headless window size only.
* **Load and performance at production scale.** The N+1 guarantee is asserted by
  query count, not by timing against a large database.
* **The MSG91 SMS provider path.** OTP delivery was exercised in test mode,
  which is how the environment is configured. The live SMS integration was not
  called.
* **Screen-reader behaviour.** ARIA roles, labels and states are asserted in the
  DOM; no run with an actual screen reader was done.
* **Cloudflare R2 itself.** No R2 account or credentials existed when
  `icon_storage` was written, so every storage test runs against a bucket that
  lives in a Python dictionary. The signing is verified against AWS's published
  test vector, but the real HTTP conversation with Cloudflare — the signature as
  R2 validates it, presigned URL acceptance, a custom domain, CORS — is unproven.
  The **Test connection** button exists for exactly this and round-trips a real
  object; press it before starting a migration. See
  `docs/STORAGE_BACKENDS.md` section 11.
* **A migration at production filestore scale.** The job is exercised over five
  objects per test, not over a full filestore, so batch sizing and total
  duration on real data are unmeasured. Nothing about it is size-dependent by
  design (one batch per transaction, a resumable cursor), but that is an argument,
  not a measurement.
