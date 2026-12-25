# Changelog

## 2026-12-25 — Back end for the new app design

Additions only: no API field was renamed or removed, and layouts without the new settings are served as
before. `docs/DYNAMIC_HOME_BUILDER.md` describes the settings and the fields.
Versions: `icon_base` 19.0.1.1.0, `icon_mobile_api` 19.0.1.7.0, `icon_admin` 19.0.1.2.0,
`icon_home_builder` 19.0.1.6.0. Upgrade all four together.

### Added

* **Display styles** for four kinds of home section, and two new kinds: **Quality Checks** and
  **Service Links**. Both preview in the back office.
* **Card colours** on the brand form (`app_tint`, `app_glow`), sent on every product card. The upgrade
  fills in Apple, Samsung, OnePlus, OPPO, Vivo and Google, only where the field is empty.
* **Transparent photos are recognised** when a product photo is saved, so the app never puts a white
  box on navy: `image_is_cutout` on cards, `gallery` on the product page.
* **"Notify me"** on a sold-out phone: `icon.stock.alert`, three endpoints, a job every 15 minutes, and
  the list *Inventory > Customers Waiting*.
* Hero banners: *Picture fit*, and the placement *Hero Card (portrait)*, which stays off `/shop/home`.
* `tools/replace_silhouette_images.py` and `tools/build_new_home_drafts.py`. Both only print unless
  given `--apply`. The second takes `--only-hero`, for the new hero on top of the present page.
* *Check for problems* warns when a hero card section is not the first one, and about a hero picture
  that is missing or will be cropped. It also warns about a tile that opens an empty or unpublished
  collection.
* `tools/build_kind_collections.py` makes the three empty collections behind "Find Your Kind of Phone" and
  prints the phones to choose from. `build_new_home_drafts.py --only-kinds` adds that section alone, and
  `--only-budget` the new Shop by Budget in the place of the present one. A full run now switches the old sections off whenever it adds one, not only the first time.

* **More Specifications** on the phone model form: a manager adds any row, such as Weight or SIM, with names
  suggested from those in use. They are sent in the same `specs` object, after the fields, so the app shows them
  without an update, and they appear on the website's phone page. `icon_base` 19.0.1.2.0, `icon_refurb`
  19.0.1.5.0, `icon_mobile_api` 19.0.1.8.0.
* `network` on a phone model has no default any more. It used to say 5G on every phone nobody had checked.
* `tools/run_load_catalog_webp.py` loads the brands and models with their pictures as WebP.
* `sales_rank` on every phone of a Ranked Product List, counted from confirmed orders.
* **An easier Home Page Studio** (`icon_home_builder` 19.0.1.7.0). The phone stands beside the settings and
  follows what is typed; *Add a section* is a gallery with drawings; a section that customers would not see says
  why; publishing first lists those sections. The section form has the tabs *Content, Look, When tapped, Dates* and
  *Advanced*. On the page's form, the rarely used actions moved to the *Settings* tab. No API change.

### Fixed

* The website shows Indian shoppers the price with GST, as the app does (`icon_website` 19.0.1.2.0). Odoo went back
  to the price without tax whenever the company's address was edited.
* `ops/setup_india_gst.py` left the default purchase tax at 5%, and did not touch the website's price display.
* The studio lost typed text that was not saved when another section was chosen.
* Moving or changing a row on the layout form before saving ended in "NewId is not JSON serializable".
* The section form warned that "See all" stays hidden on phone lists where the app does show it.
* The Media Library refused every WebP picture, although WebP is on its list of formats.
* Restoring a layout version lost the featured phone, and moved the accent colour, card size, ranking,
  discount and editorial label into *Advanced JSON Config*, where they overruled the form from then on.

## 2026-12-17 — Production audit fixes

Each fix has a regression test in `icon_admin/tests/test_production_audit.py`.
`docs/PRODUCTION_SETUP.md` lists what is left to configure.

### What works differently for the team

* **The status of a sell request or repair changes through its buttons only**, also for managers.
  Cards can no longer be dragged between columns. Only a Store Manager changes the final price, and
  only between the inspection and the purchase.
* **Exchange orders are not shipped until the trade-in is collected** with *Buy Device*. The credit
  follows the inspected price, and cancelling the trade-in takes it back.
* **Online orders are not shipped until they are paid**, and used or refurbished units not until they
  pass their quality check. A failed unit moves to *iCON QC Hold* and leaves the shop.
* **Paid orders that need a decision** are a new row on the dashboard: paid but out of stock, paid
  twice, or short after a trade-in.
* **Store Managers** now have Sales and Inventory access. Pickup agents can buy a device without
  Purchase access.
* **Paying for a device books its vendor bill and payment**, from the first cash or bank journal.
* Cancelling a repair cancels its quotation and repair order. A device already received into stock has
  to be returned before its request can be cancelled.

### Security

* A Business Administrator could grant Settings with a `(4, id, 0)` command. Every command is now
  read in full, and the groups a user ends up with are checked as well.
* Login codes are returned by the API only with both the parameter and `ICON_OTP_TEST_MODE=1`. Five
  codes an hour per number, 30 per address (`icon_mobile_api.otp_ip_hourly_limit`).
* App sessions can be ended from the back office, not edited.

### Payments

* The Razorpay webhook recognises in-app payments by their Razorpay order. A scheduled job asks
  Razorpay about unreported ones every 10 minutes.
* A signature only confirms the order it was opened for, at that amount, once captured.
* A confirmation mail that cannot be made no longer blocks the accounting of a payment.

### Platform

* Checkouts of the same phone queue instead of colliding. 50 simultaneous buyers: 23 database
  conflicts before, none after, and about 60% more orders a second on the same machine.
* `icon_mobile_api` now depends on `payment_razorpay`.
* Docker needs `ODOO_ADMIN_PASSWORD`. New: `docker-compose.prod.yml` (HTTPS, workers), a GitHub
  workflow that runs the Odoo tests, `ops/check_production.py`, `ops/setup_india_gst.py` and
  `Start-IconNative.ps1 -Upgrade`.

## 2026-12-07 — Selectable attachment storage, with Cloudflare R2

One new addon, `addons/icon_mobile/icon_storage`. Installing it changes nothing
by itself: attachments keep going to the local filestore until an administrator
selects otherwise. No Flutter code was changed, and no application or API URL
changed.

### Added

* **`icon_storage` addon** (`19.0.1.0.0`). Adds Cloudflare R2 as a second,
  selectable backend for `ir.attachment`, through Odoo's own
  `ir_attachment.location` parameter. Four models: the settings page
  (`TransientModel`), the migration job and its failure lines, and the garbage
  collection queue.
* **Backend selector** in *Settings → Attachment Storage*, system administrator
  only, with a **Test connection** button that uploads, downloads and deletes a
  real probe object. Takes effect immediately, no restart.
* **Credentials from the environment, odoo.conf or the database**, in that order
  of precedence. `STORAGE_BACKEND` and `R2_*` are wired through
  `docker-compose.yml` and documented in `.env.example`, so a container comes up
  on R2 without anyone opening a page. A value fixed by the environment is shown
  read-only on the settings page rather than silently ignored.
* **Three delivery modes.** `signed` (default): Odoo answers a 302 to a
  presigned URL, the bucket stays private and access control keeps working.
  `public`: a permanent redirect through a custom domain. `proxy`: Odoo streams
  the bytes. Redirects use Odoo's own `Stream(type='url')`, which is why no app
  or API URL had to change. Only images are redirected by default; asset
  bundles, PDFs and downloads keep their exact headers.
* **Resumable migration** in either direction: one batch per cron run, each in
  its own transaction, a cursor over distinct object names, self-verifying (the
  object name is the sha1 of its content), with per-object failure records,
  retry, and a dry run. It never deletes the source copy. CLI equivalent:
  `addons/icon_mobile/tools/run_storage_migrate.py`.
* **Garbage collection** for bucket objects no attachment references any more,
  with the 24-hour grace period and shared-content check of Odoo's own filestore
  collector.
* **`docs/STORAGE_BACKENDS.md`** — bucket setup, delivery trade-offs, the
  cutover and rollback runbooks, reclaiming local disk, and troubleshooting.

### Changed

* `ir.attachment`: the `r2` branch of `_file_write`, `_file_read`, `_file_delete`
  and `_get_storage_domain`, plus `_to_http_stream` (core builds a local-path
  stream whenever `store_fname` is set, which is wrong for a remote backend).
* An attachment's `store_fname` keeps its content-addressed `<ab>/<sha1>` shape
  in both backends, so selecting one is a parameter change and never a data
  rewrite, and reads fall through to the other backend — which is what makes the
  selector non-destructive in either direction, even mid-migration.
* An upload that cannot reach R2 falls back to the local filestore and logs an
  error, rather than losing bytes a user submitted.

## 2026-12-06 — iCON Store administration panel

Odoo becomes a dedicated iCON Store business management workspace. One new
addon, `addons/icon_mobile/icon_admin`. No separate admin application was built,
and the Flutter customer and staff apps were not changed.

### Added

* **`icon_admin` addon** (`19.0.1.0.0`). Adds no business models and no business
  tables: its only model is an `AbstractModel` holding one read-only aggregation
  method. Every screen reads records the existing iCON modules already own.
* **iCON Business Administrator role** (`icon_admin.group_icon_admin`). Runs the
  business; cannot reach Apps, Settings, the developer tools, the security groups
  or database management. The system administrator keeps every right it had and
  additionally gains the workspace.
* **Server-side privilege-escalation guard** on `res.users.write` and `create`.
  A business administrator cannot grant `base.group_system` or
  `base.group_erp_manager`, or a group that implies one, to itself or to anyone
  else — through the form, direct RPC, or a hand-made request.
* **Dashboard** as the landing page, computed from the live database with
  grouped ORM aggregation: money tiles, a "needs attention" list, count cards per
  business area, four charts, and date and store filters. Every figure links
  through to the matching filtered Odoo view. No hardcoded or fabricated values.
* **Sidebar navigation** for the iCON workspace: expandable groups, nested
  submenus, icons, active highlighting, a collapsed rail, a tablet overlay, and
  permission-based visibility taken from Odoo's own menu tree. Native actions,
  breadcrumbs and browser history keep working.
* **Improved administration screens** for sell requests, repairs, refurbished
  stock, device units, the marketplace, the catalog and the app content: full
  status labels with no truncation, sensible column widths, date and currency
  formatting, and more filters and group-bys.
* **Nine business reports** as native pivot, graph and list views: sales,
  buyback, repair, inventory, marketplace, customer, store, and performance per
  pickup agent and per technician.
* **Customer history** on the contact form as three smart buttons — sell
  requests, repairs, marketplace ads — each opening the existing filtered list.
* **48 automated tests**, including two tours that run in real headless Chrome.
* **Documentation**: implementation, user guide, security and roles, backup,
  restore, database migration, test report, known issues.
* **Operations tooling** (added earlier the same day): `ops/Backup-IconProject.ps1`,
  `ops/Verify-IconBackup.ps1`, `ops/Restore-IconProject.ps1`.

### Changed

* **Existing iCON menu items were reparented**, not recreated. Every XML ID,
  action and bookmark still resolves; only `parent_id` and `sequence` changed.
* **Unrelated applications are hidden for the business administrator only**,
  through Odoo's supported `_load_menus_blacklist` hook, which filters per user
  at load time. No standard menu record was edited, no module was uninstalled,
  and no other user's navigation changed.
* **`base.group_system` now implies `icon_admin.group_icon_admin`**, so the
  system administrator can use the new workspace. It loses nothing: a companion
  record rule restores its unrestricted access to user records.
* **The landing page** for business administrators is the dashboard, set through
  `res.users.action_id` ("Home Action"). A user who has chosen their own home
  action keeps it, and the system administrator's is untouched.
* **`aria-expanded` and `aria-pressed` now carry the strings `"true"` and
  `"false"`.** OWL renders a boolean `t-att-` value as an HTML boolean
  attribute, which assistive technology does not announce as a state. Found by a
  browser test.
* **The customer app shows both ways of switching service at once.** Asked for
  directly. The one-bar layout now also carries the segmented service switcher
  above Store, Market and Repair — inside Store's collapsing header and as a
  fixed bar above the other two, exactly where the classic layout puts it.
  Both controls drive the same state, so they cannot disagree; Sell and Account
  get no switcher because they are not services. The classic layout and the
  Account setting that chooses between layouts are untouched. 165 Flutter tests
  pass, including a new one pinning this behaviour.
* **The customer history counts no longer use `sudo()`.** They are computed with
  the caller's own rights, so the figure agrees with what the button beside it
  opens, and a user who cannot read the model sees zero rather than a count they
  cannot act on.

### Restricted

* **Ordinary staff can now read only the marketplace conversations that were
  reported or closed**, instead of all of them. Store managers and business
  administrators keep full moderation access, and the mobile API is unaffected.
  This is the one behaviour change that takes access away; announce it to the
  team before deploying. `docs/DATABASE_MIGRATION.md` names the two rules to
  delete to restore the old behaviour.
* Multi-company record rules added on `icon.mobile.token` and
  `icon.device.model`.

### Unchanged

* **The mobile REST API.** 56 endpoint calls were compared between a database
  with `icon_admin` installed and the same data without it: identical status
  codes, identical response structures, zero differences. Customer OTP login and
  staff password login both still work.
* **The Flutter staff app and every customer feature.** No screen, API call or
  workflow changed. The one Flutter edit is the navigation change listed under
  *Changed* below; nothing else in `mobile/` was touched.
* **Existing staff security.** Staff / Technician and Store Manager keep exactly
  the rights they had.
* **Odoo core.** No core file was modified, and there is no DOM manipulation.

### Deployed

* `icon_admin` was installed on the live database `icon_native_dev` on
  2026-12-06, after a fresh backup that verified 18/18. Business data counts are
  identical before and after, the system administrator kept every right, and a
  full customer login over the mobile API works end to end. `docs/TEST_REPORT.md`
  section 7 has the evidence.
* Relabelled the customer-history count fields to clear four duplicate-label
  warnings the install surfaced. No user-visible change: the form buttons set
  their own labels.

### Still open

* The live database has no dedicated Business Administrator **user** yet. The
  role exists and the only account holding it is the system administrator, which
  holds it by implication. Creating the shop's administrator account — with a
  password only they know — is the remaining step.
* See `docs/KNOWN_ISSUES.md` for the features the current data model cannot
  support, which were documented rather than faked.
