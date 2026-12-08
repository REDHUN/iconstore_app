# Database migration

Audience: whoever installs this change on a live iCON database.

## 1. What this change does to the database

Installing `icon_admin` is an **additive** migration. It is worth being precise
about that, because it is the basis for calling the change safe.

### Tables

**None are created, altered or dropped.** `icon_admin` defines exactly one
Python model, `icon.admin.dashboard`, and it is an `AbstractModel` — it has no
table. The models in `models/` are all `_inherit` of existing models.

### Columns

**None are added.** The fields `icon_admin` adds to `res.partner` are three
`One2many` relations (which are not columns) and three non-stored computed
integers (which are not columns either). `res.users` and `ir.ui.menu` gain
behaviour, not fields.

### Rows

New rows are inserted, which is what installing any module does:

| Table | What is added |
| --- | --- |
| `res_groups` | one group, `icon_admin.group_icon_admin` |
| `ir_model_access` | six rows |
| `ir_rule` | eight rows |
| `ir_act_window`, `ir_act_client` | the new actions, including the dashboard |
| `ir_ui_view` | the view extensions and the new refurbished-stock views |
| `ir_model_data` | the XML IDs for all of the above |
| `ir_module_module` | `icon_admin` marked installed |

### Rows that are updated

| Table | Change |
| --- | --- |
| `res_groups` | `base.group_system` gains `icon_admin.group_icon_admin` in `implied_ids` — the system administrator gains access, loses none |
| `ir_ui_menu` | existing iCON menu items get a new `parent_id` and `sequence` |
| `res_users` | `action_id` is set for business administrators who have no home action of their own |

**No record is deleted.** No existing XML ID changes, so bookmarks, external
references and other modules' `ref()` calls keep resolving. The menu items are
reparented in place rather than replaced, which is why nothing that points at
them breaks.

### Behaviour changes to existing data access

One is worth calling out because it *restricts* rather than adds: a new record
rule means ordinary staff (`icon_base.group_icon_user`) can now read only those
marketplace conversations that were reported or closed, instead of all of them.
Store managers and business administrators keep full moderation access, and the
mobile API is unaffected. This is a deliberate privacy improvement, not a
side-effect. If you need the old behaviour, delete
`icon_admin.rule_icon_marketplace_thread_staff` and
`icon_admin.rule_icon_marketplace_message_staff`.

## 2. Reversibility

There is no data migration to undo, so uninstalling `icon_admin` removes its
rows and returns the menu tree to where it was. This was exercised: the baseline
database used for the API comparison in `docs/TEST_REPORT.md` was produced by
installing `icon_admin` on a restored copy and then uninstalling it.

The real safety net is the verified backup, not the uninstall. See
`docs/RESTORE_GUIDE.md`.

## 3. Procedure

Everything below was performed on `icon_admin_test`, a copy restored from the
verified backup. The live database has not been touched.

### Step 1 — back up, and verify the backup

```powershell
.\ops\Backup-IconProject.ps1 -Label pre_icon_admin_install
.\ops\Verify-IconBackup.ps1 -BackupDirectory "D:\icon_backups\pre_icon_admin_install_<timestamp>"
```

Verification restores the dump into an isolated database, compares record
counts, samples the filestore against the restored attachments, and drops the
isolated database afterwards. **If it does not end with "Verification passed",
stop.** Do not install anything.

### Step 2 — record the counts you will compare afterwards

```powershell
$env:PGPASSWORD = (Get-Content -Raw .\.local-native\db-password).Trim()
& 'C:\Program Files\PostgreSQL\18\bin\psql.exe' -h 127.0.0.1 -p 55440 -U icon_local -d icon_native_dev -At `
  -c "select (select count(*) from res_users), (select count(*) from res_partner),
             (select count(*) from icon_buyback_order), (select count(*) from icon_repair_booking),
             (select count(*) from icon_marketplace_listing), (select count(*) from sale_order),
             (select count(*) from stock_lot)"
$env:PGPASSWORD = $null
```

Read the password from the file rather than typing it; never paste it into a
document, a log or a commit message.

### Step 3 — rehearse on a copy first

Restore the backup into a scratch database and install there. This is not
optional advice; it is how the install was developed.

```powershell
.\ops\Restore-IconProject.ps1 -BackupDirectory "D:\icon_backups\<backup>" -TargetDatabase icon_admin_rehearsal
```

```powershell
& "$odoo\python\python.exe" "$odoo\server\odoo-bin" -c .local-native\odoo.conf `
   -d icon_admin_rehearsal --db_port 55440 --db-filter="^icon_admin_rehearsal$" `
   --no-http --stop-after-init -i icon_admin --logfile install.log
```

Then run the tests against it (`docs/TEST_REPORT.md`, section 2) and compare the
counts from step 2. They must be identical.

### Step 4 — install on the live database

Stop the live Odoo first, so no request is served mid-install.

```powershell
& "$odoo\python\python.exe" "$odoo\server\odoo-bin" -c .local-native\odoo.conf `
   -d icon_native_dev --db_port 55440 --no-http --stop-after-init `
   -i icon_admin --logfile install_live.log
```

Read the log before starting Odoo again. `grep -iE "ERROR|CRITICAL|Traceback"`
must come back empty.

### Step 5 — verify afterwards

1. Re-run the count query from step 2. Every number must match.
2. `select count(*) from ir_model_data where module = 'icon_admin'` — non-zero.
3. Sign in as the system administrator: Apps, Settings and the technical menu
   are all still there.
4. Sign in as a business administrator: the dashboard opens, the sidebar works,
   Apps and Settings are absent.
5. Call the mobile API: `/api/v1/config` returns `{"ok": true, ...}`, and a
   customer and a staff login both still work. The full endpoint comparison is
   in `docs/TEST_REPORT.md`.

### If step 4 or 5 goes wrong

Follow `docs/RESTORE_GUIDE.md`. A rollback over the live database asks you to
type the database name and takes its own safety dump first; it will not
overwrite anything silently.

## 4. Things this change does not do

* It does not reset or recreate any database.
* It does not load demo data. `icon_base`, `icon_repair` and `icon_refurb` do
  declare demo files, but Odoo only loads a module's demo data when that module
  is installed on a database created with demo data enabled. `icon_admin`
  declares none of its own, and installing it does not re-run anybody else's.
  Confirm with `select demo from ir_module_module where name = 'icon_admin'`
  after the install.
* It does not duplicate records: every menu item is reparented, not recreated.
* It does not require a destructive or irreversible migration step, and so
  nothing here needs the approval that one would.

## 5. Installing `icon_storage` (2026-12-07)

A second, separate addon, and a second additive migration. It can be installed
independently of `icon_admin`.

### Tables

**Four are created, none are altered or dropped:**

| Table | Holds |
| --- | --- |
| `icon_storage_migration` | one row per migration job |
| `icon_storage_migration_line` | one row per failed object, so failures can be retried |
| `icon_storage_gc_entry` | bucket keys queued for cleanup |
| `icon_storage_config` | the settings page, a `TransientModel`; rows are vacuumed by Odoo |

`ir_attachment` gains **no column**. The `r2` branch is behaviour on the existing
model, not schema.

### Rows

New rows, as with any install: the module record, four model records, access
rules, four menu items, four views and three actions, two `ir.cron` records (the
migration worker, created **inactive**; the daily cleanup, active), and five
`ir.config_parameter` rows — including `ir_attachment.location = file`, which is
Odoo's own default and therefore not a change in behaviour.

### Existing data

**No attachment row is read or written by the install.** `store_fname` values are
not touched then, nor by a migration afterwards: the object name is the same in
both backends by design.

### Reversibility

Uninstalling drops the four tables and puts `ir_attachment.location` back to
`file` automatically. The one thing uninstalling cannot repair: an object whose
bytes exist only in the bucket becomes unreadable, because the code that can
fetch it is gone. **Run a "Cloudflare R2 → local filestore" migration before
uninstalling.** `docs/STORAGE_BACKENDS.md` section 9.

Selecting a backend is itself reversible at any time, including halfway through a
migration, because reads fall through to the other backend. That is a property of
the design, and it is covered by tests (`docs/TEST_REPORT.md` section 8).
