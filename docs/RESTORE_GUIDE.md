# iCON Store — restore and rollback guide

This guide returns the project to the state captured by a verified backup.

**Reference backup for the admin-panel work**

| | |
| --- | --- |
| Backup directory | `D:\iCON_Backups\pre_admin_upgrade_20261206_152526` |
| Created | 2026-12-06 09:55:26 UTC |
| Database dump | `database\icon_native_dev.dump` (6.8 MB, SHA-256 `61807BE0E6304CCE…`) |
| Filestore | `filestore\icon_native_dev` (5 196 files, 122.9 MB) |
| Git checkpoint | `main` @ `e56fef427c15eb0241a4cdc8870ac6bff621131b` |
| Verification | 18 of 18 checks passed — `documentation\verification_report.md` |

The environment this backup was taken from:

| | |
| --- | --- |
| Odoo | 19.0-20261203, `C:\Program Files\Odoo 19.0.20261203` |
| PostgreSQL | 18.4, cluster at `.local-native\pgdata`, port **55440** |
| Database | `icon_native_dev`, user `icon_local` |
| Data directory | `.local-native\odoo-data` |
| HTTP port | 8099 |
| Configuration | `.local-native\odoo.conf` |

---

## 0. Before you restore

Restoring over the live environment destroys everything created after the backup
was taken. Decide which of the three situations you are in.

| Situation | What to do |
| --- | --- |
| You only want to look at the old data | [Restore into a scratch database](#2-safe-restore-into-a-scratch-database). Nothing live is touched. |
| A module upgrade failed and Odoo will not start | [Recover from a failed module upgrade](#6-recovering-from-a-failed-module-upgrade). Often no full rollback is needed. |
| You want the whole project back as it was | [Full rollback](#3-full-rollback-of-the-live-environment). Destructive, and it asks for confirmation. |

`Restore-IconProject.ps1` always checks the backup's SHA-256 checksums before it
writes anything, and it always takes a safety dump of the current live database
before replacing it. A mistaken rollback is therefore still reversible.

---

## 1. Stop the running application

A restore over the live environment must not run while Odoo holds the database.

```powershell
# Find Odoo
Get-CimInstance Win32_Process -Filter "Name='python.exe'" |
  Where-Object { $_.CommandLine -match 'odoo-bin' } |
  Select-Object ProcessId, CommandLine
```

Press **Ctrl+C** in the window running `Start-IconNative.ps1`, or:

```powershell
Stop-Process -Id <ProcessId>
```

Leave PostgreSQL running — the restore needs it. Confirm it is up:

```powershell
& 'C:\Program Files\PostgreSQL\18\bin\pg_ctl.exe' -D 'D:\development\oodo\icon_mobile_phone_marketplace\.local-native\pgdata' status
```

If it is stopped:

```powershell
& 'C:\Program Files\PostgreSQL\18\bin\pg_ctl.exe' `
  -D 'D:\development\oodo\icon_mobile_phone_marketplace\.local-native\pgdata' `
  -l 'D:\development\oodo\icon_mobile_phone_marketplace\.local-native\postgres.log' `
  -o '-p 55440 -h 127.0.0.1' -w start
```

---

## 2. Safe restore into a scratch database

This is the default behaviour and it never touches `icon_native_dev`.
Odoo may keep running while you do it.

```powershell
cd D:\development\oodo\icon_mobile_phone_marketplace
.\ops\Restore-IconProject.ps1 `
  -BackupDirectory 'D:\iCON_Backups\pre_admin_upgrade_20261206_152526' `
  -TargetDatabase 'icon_inspect' `
  -RestoreFilestore
```

To open it in a browser, start a second Odoo on another port. `dbfilter` in
`odoo.conf` only allows the live database, so clear it on the command line:

```powershell
$odoo = 'C:\Program Files\Odoo 19.0.20261203'
& "$odoo\python\python.exe" "$odoo\server\odoo-bin" `
  -c .local-native\odoo.conf -d icon_inspect --db_port 55440 `
  --db-filter= --http-port 8098 --logfile=
# then open http://localhost:8098/web/login
```

Remove the scratch copy when you are done:

```powershell
$env:PGPASSWORD = (Get-Content -Raw .\.local-native\db-password).Trim()
& 'C:\Program Files\PostgreSQL\18\bin\dropdb.exe' -w -h 127.0.0.1 -p 55440 -U icon_local --if-exists icon_inspect
$env:PGPASSWORD = $null
Remove-Item .\.local-native\odoo-data\filestore\icon_inspect -Recurse -Force
```

---

## 3. Full rollback of the live environment

**Destructive.** Everything created after 2026-12-06 09:55 UTC is lost.
Do step 1 first, then:

```powershell
cd D:\development\oodo\icon_mobile_phone_marketplace
.\ops\Restore-IconProject.ps1 `
  -BackupDirectory 'D:\iCON_Backups\pre_admin_upgrade_20261206_152526' `
  -OverwriteLiveDatabase -RestoreFilestore -RestoreSource -RestoreConfiguration
```

The script will:

1. verify every checksum in the backup, and stop if one does not match;
2. refuse to run while Odoo is running;
3. print a warning and **wait for you to type `icon_native_dev`** — anything else aborts with nothing changed;
4. take a safety dump of the current database to
   `D:\iCON_Backups\pre_rollback_safety_<timestamp>\icon_native_dev.before_rollback.dump`;
5. disconnect sessions, drop and recreate `icon_native_dev`, and restore the dump;
6. move the current filestore aside to `filestore\icon_native_dev.replaced_<timestamp>` (it is **not** deleted) and restore the backup copy;
7. move `addons\` and `mobile\` aside to `addons.replaced_<timestamp>` and `mobile.replaced_<timestamp>`, and restore the backup copies;
8. restore `odoo.conf` and `db-password`, keeping the current ones alongside.

Then restore the source tree through Git as well (section 4), and restart (section 5).

### Restoring one piece at a time

| Piece | Flags |
| --- | --- |
| Database only, over the live one | `-OverwriteLiveDatabase` |
| Filestore only | `-SkipDatabase -RestoreFilestore` |
| Source only | `-SkipDatabase -RestoreSource` |
| Configuration only | `-SkipDatabase -RestoreConfiguration` |

The database and the filestore belong together. If you restore one of them over
the live environment, restore the other as well, or attachments will be missing
or will point at files that no longer match their records.

---

## 4. Restoring the source through Git

The backup also contains the Git checkpoint, which is the cleanest way back for
code. `main` @ `e56fef427c15eb0241a4cdc8870ac6bff621131b` is the pre-admin state.

```powershell
cd D:\development\oodo\icon_mobile_phone_marketplace
git status                       # see what is uncommitted
git stash push -u -m "work in progress before rollback"   # keep it, do not lose it
git checkout main
git reset --hard e56fef427c15eb0241a4cdc8870ac6bff621131b
```

The branch `backup/pre-admin-20261206-093108` points at the same checkpoint, so

```powershell
git checkout backup/pre-admin-20261206-093108
```

also gets you there without moving `main`.

Uncommitted work that existed when the backup was taken is preserved twice: as
`source\uncommitted_changes.patch` inside the backup, and in the copied source
tree. Re-apply the patch with:

```powershell
git apply 'D:\iCON_Backups\pre_admin_upgrade_20261206_152526\source\uncommitted_changes.patch'
```

Do not restore Git history from the backup — the backup holds a working copy,
not the repository. Use the commands above instead.

---

## 5. Restart and verify

```powershell
cd D:\development\oodo\icon_mobile_phone_marketplace
.\Start-IconNative.ps1
```

Then check all of the following.

| Check | Expected |
| --- | --- |
| `.local-native\odoo.log` tail | `Registry loaded`, no `ERROR` or `CRITICAL` |
| <http://localhost:8099/web/login> | the login page appears |
| Log in as the administrator | the backend opens |
| <http://localhost:8099/api/v1/config> | `{"ok": true, …}` |
| Odoo → Apps → installed | 105 modules, the seven `icon_*` modules `installed` |
| Open a sell request, a repair booking and a refurbished product | records are present and attachments/images load |
| Flutter app: customer login and staff login | both work against the restored backend |

Record counts to compare against (as recorded in the backup manifest):

```
res_users 12   res_partner 18   ir_attachment 13543   ir_model 518   icon_* tables 28
```

Read them from the restored database with:

```powershell
$env:PGPASSWORD = (Get-Content -Raw .\.local-native\db-password).Trim()
& 'C:\Program Files\PostgreSQL\18\bin\psql.exe' -w -h 127.0.0.1 -p 55440 -U icon_local -d icon_native_dev -Atc `
  "select 'users='||(select count(*) from res_users)||' partners='||(select count(*) from res_partner)||' attachments='||(select count(*) from ir_attachment)"
$env:PGPASSWORD = $null
```

If images or attachments do not load, the filestore and the database are out of
step: restore the filestore from the same backup directory as the database dump.

---

## 6. Recovering from a failed module upgrade

A failed `-u` leaves modules in state `to upgrade` and Odoo may refuse to start.
Try these in order; a full rollback is usually unnecessary.

**a. Read the error first.**

```powershell
Get-Content .\.local-native\odoo.log -Tail 120 | Select-String -Pattern 'ERROR|CRITICAL|Traceback' -Context 0,8
```

**b. Fix the module and upgrade again.** Most failures are a bad XML view or a
field that does not exist. Correct it, then:

```powershell
$odoo = 'C:\Program Files\Odoo 19.0.20261203'
& "$odoo\python\python.exe" "$odoo\server\odoo-bin" `
  -c .local-native\odoo.conf -d icon_native_dev --db_port 55440 `
  -u icon_admin --stop-after-init --no-http
```

**c. If a module is stuck in `to upgrade` and blocks startup**, reset its state so
Odoo boots and you can work in the interface again. This changes module state
only; it does not touch business data:

```powershell
$env:PGPASSWORD = (Get-Content -Raw .\.local-native\db-password).Trim()
& 'C:\Program Files\PostgreSQL\18\bin\psql.exe' -w -h 127.0.0.1 -p 55440 -U icon_local -d icon_native_dev -c `
  "update ir_module_module set state='installed' where state='to upgrade'"
$env:PGPASSWORD = $null
```

**d. If a new addon will not install at all**, mark it uninstalled and restart
without it — the rest of the system keeps working:

```powershell
$env:PGPASSWORD = (Get-Content -Raw .\.local-native\db-password).Trim()
& 'C:\Program Files\PostgreSQL\18\bin\psql.exe' -w -h 127.0.0.1 -p 55440 -U icon_local -d icon_native_dev -c `
  "update ir_module_module set state='uninstalled' where name='icon_admin' and state<>'installed'"
$env:PGPASSWORD = $null
```

**e. If the upgrade changed data and you want it undone**, restore only the
database from the backup taken immediately before that upgrade (section 3). Every
upgrade step in this project is preceded by its own backup directory under
`D:\iCON_Backups`, so the loss is limited to that one step.

**f. Rehearse before touching the live database.** Restore the backup into a
scratch database (section 2) and run the upgrade there first:

```powershell
$odoo = 'C:\Program Files\Odoo 19.0.20261203'
& "$odoo\python\python.exe" "$odoo\server\odoo-bin" `
  -c .local-native\odoo.conf -d icon_inspect --db_port 55440 --db-filter= `
  -u icon_admin --stop-after-init --no-http --logfile=
```

---

## 7. Verifying a backup before you rely on it

Never trust an unverified backup. The verification actually restores the dump
into a throw-away database, compares the record counts, and checks that every
sampled attachment exists in the filestore copy. It then drops the throw-away
database.

```powershell
cd D:\development\oodo\icon_mobile_phone_marketplace
.\ops\Verify-IconBackup.ps1 -BackupDirectory 'D:\iCON_Backups\pre_admin_upgrade_20261206_152526'
```

Results are written to `documentation\verification_report.md` and
`verification_report.json` inside the backup directory. If anything fails, do not
use that backup — take a new one and find out why.

---

## 8. Secrets

`configuration\` inside each backup contains `odoo.conf` (with the database
password and the Odoo master password) and `db-password`. `Backup-IconProject.ps1`
restricts that directory to the user who created it.

- Never commit a backup directory to Git — `.gitignore` already excludes `*.dump` and `/iCON_Backups/`.
- Never paste these files into tickets, logs or chat.
- If a backup directory is copied to shared or removable storage, encrypt it first.

---

## 9. Quick reference

```powershell
# Take a backup
.\ops\Backup-IconProject.ps1
.\ops\Backup-IconProject.ps1 -Label pre_deployment

# Verify one
.\ops\Verify-IconBackup.ps1 -BackupDirectory '<dir>'

# Inspect old data without risk
.\ops\Restore-IconProject.ps1 -BackupDirectory '<dir>' -TargetDatabase icon_inspect -RestoreFilestore

# Full rollback (stop Odoo first; asks for confirmation)
.\ops\Restore-IconProject.ps1 -BackupDirectory '<dir>' -OverwriteLiveDatabase -RestoreFilestore -RestoreSource -RestoreConfiguration

# Back to the pre-admin code
git checkout main; git reset --hard e56fef427c15eb0241a4cdc8870ac6bff621131b

# Start the application
.\Start-IconNative.ps1        # http://localhost:8099/web/login
```
