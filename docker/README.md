# Docker Setup for iCON Mobile Store (Odoo 19)

## 1. Prepare Environment
1. Make sure **Docker Desktop** (Linux containers) is installed and running.
2. Copy `.env.example` to `.env` and set a strong `DB_PASSWORD`:
   ```powershell
   Copy-Item .env.example .env
   ```
3. Change `admin_passwd` inside `docker/odoo.conf` before exposing Odoo beyond localhost.

## 2. Option A — Fresh Database
```powershell
docker compose build
docker compose run --rm odoo -d icon_native_dev -i icon_store,icon_mobile_api,icon_storage --without-demo=all --stop-after-init
docker compose up -d
```
Verify:
- Odoo Web: `http://localhost:8099/web/login`
- Mobile API: `http://localhost:8099/api/v1/config`

To populate pre-rendered brand logos & repair issue images on a fresh DB:
```powershell
cmd /c "docker compose exec -T odoo odoo shell -c /etc/odoo/odoo.conf -d icon_native_dev --no-http < addons\icon_mobile\tools\run_upload_brand_logos.py"
cmd /c "docker compose exec -T odoo odoo shell -c /etc/odoo/odoo.conf -d icon_native_dev --no-http < addons\icon_mobile\tools\run_upload_repair_issues.py"
```

## 3. Option B — Migrate Local `.local-native` Data to This or Another Computer
PostgreSQL dumps **do not** include Odoo binary images; those live in `.local-native/odoo-data/filestore/icon_native_dev/`. Both must be transferred to the target machine.

> **Or put the images in Cloudflare R2 instead.** With `STORAGE_BACKEND=r2` both
> machines read the same bucket, and only the database dump has to move — the
> `filestore.tar.gz` steps below become unnecessary. See
> `docs/STORAGE_BACKENDS.md`.

### Step 1: On the source PC (export DB + filestore archive)
```powershell
$env:PGPASSWORD = (Get-Content -Raw .local-native\db-password).Trim()
& "C:\Program Files\PostgreSQL\18\bin\pg_dump.exe" -h 127.0.0.1 -p 55440 -U icon_local -Fc -f icon_native_dev.dump icon_native_dev
tar -C .local-native\odoo-data\filestore\icon_native_dev -czf filestore.tar.gz .
```
Copy `icon_native_dev.dump` and `filestore.tar.gz` (plus `.env`) to the target computer's project folder.

### Step 2: On the target computer (restore DB + filestore into Compose volumes)
```powershell
# 1. Start PostgreSQL and restore the database dump
docker compose up -d db
docker compose exec -T db createdb -U icon_local icon_native_dev
cmd /c "docker compose exec -T db pg_restore -U icon_local -d icon_native_dev --no-owner < icon_native_dev.dump"

# 2. Start Odoo container so its exact Compose volume is mounted
docker compose up -d --build odoo

# 3. Extract filestore directly into /var/lib/odoo/filestore/icon_native_dev and fix ownership
docker compose exec -T --user root odoo sh -c "mkdir -p /var/lib/odoo/filestore/icon_native_dev"
docker compose cp filestore.tar.gz odoo:/tmp/filestore.tar.gz
docker compose exec -T --user root odoo sh -c "tar -xzf /tmp/filestore.tar.gz -C /var/lib/odoo/filestore/icon_native_dev && rm -f /tmp/filestore.tar.gz && chown -R odoo:odoo /var/lib/odoo/filestore"

# 4. Restart Odoo
docker compose restart odoo
```

### Step 3: Verify images are served on the target computer
```powershell
docker compose exec -T odoo sh -c "ls /var/lib/odoo/filestore/icon_native_dev | wc -l"
curl.exe -I http://localhost:8099/web/image/icon.device.brand/1/logo
curl.exe -I http://localhost:8099/web/image/icon.device.model/1/image_512
curl.exe -I http://localhost:8099/web/image/icon.repair.issue/1/image_512
```
All three endpoints must return `HTTP/1.1 200 OK` with `Content-Type: image/...` (not `404`).

## 4. Flutter App Connection
- Android emulator on the same host uses `http://10.0.2.2:8099` (`kDefaultApiUrl`).
- Connecting to Docker on **another computer** on the LAN: set `http://<TARGET-PC-LAN-IP>:8099` in the app (`Account > Server` or login screen), or build with `--dart-define=API_URL=http://<TARGET-PC-LAN-IP>:8099`.
- Ensure Windows Firewall / host firewall on the target computer allows inbound TCP port `8099`.

## 5. Attachment Storage (local disk or Cloudflare R2)
Images are stored on the `icon_odoo_data` volume by default. To keep them in Cloudflare R2
instead, set `STORAGE_BACKEND=r2` and the `R2_*` values in `.env` (see `.env.example`), or
configure it at **Settings > Attachment Storage** with no restart. The bucket setup, the
delivery trade-offs, and the cutover and rollback runbooks are in `docs/STORAGE_BACKENDS.md`.

Verify before migrating anything:
```powershell
# Settings > Attachment Storage > Storage settings > "Test connection"
```
