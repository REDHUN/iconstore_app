# Docker Setup for iCON Mobile Store (Odoo 19)

## 1. Prepare Environment
Run all commands from the project root, not the `docker` directory.
Stop any native Odoo instance using port `8099` before starting Compose.

1. Make sure **Docker Desktop** (Linux containers) is installed and running.
2. Copy `.env.example` to `.env` and set a strong `DB_PASSWORD` and `ODOO_ADMIN_PASSWORD`:
   ```powershell
   Copy-Item .env.example .env
   ```
3. For a public server read `docs/PRODUCTION_SETUP.md` first. For development, set `ICON_OTP_TEST_MODE=1` in `.env` to see login codes in the app.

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
# Adjust the pg_dump.exe path if your PostgreSQL version/install location differs
& "C:\Program Files\PostgreSQL\18\bin\pg_dump.exe" -h 127.0.0.1 -p 55440 -U icon_local -Fc -f icon_native_dev.dump icon_native_dev
tar -C .local-native\odoo-data\filestore\icon_native_dev -czf filestore.tar.gz .
```
> **Is the source shop on Cloudflare R2?** Then `filestore.tar.gz` lacks the photos
> that exist only in the bucket. Run a migration *Cloudflare R2 → local filestore*
> first (`docs/STORAGE_BACKENDS.md`, section 7) if the target gets its own photos.

Copy `icon_native_dev.dump` and `filestore.tar.gz` (plus `.env`) to the target computer's project folder.

The dump holds passwords and keys. Carry it on a USB stick and never put it in git.

### Step 2: On the target computer (restore DB + filestore into Compose volumes)
```powershell
# 1. Start PostgreSQL, wait until healthy, and restore the database dump
docker compose up -d --wait db
docker compose exec -T db createdb -U icon_local icon_native_dev
cmd /c "docker compose exec -T db pg_restore -U icon_local -d icon_native_dev --no-owner < icon_native_dev.dump"

# 2. Build the Odoo image and populate the filestore BEFORE starting Odoo
docker compose build odoo
docker compose run --rm --no-deps --user root -T -v "${PWD}:/backup:ro" --entrypoint sh odoo -c "mkdir -p /var/lib/odoo/filestore/icon_native_dev && tar -xzf /backup/filestore.tar.gz -C /var/lib/odoo/filestore/icon_native_dev && chown -R odoo:odoo /var/lib/odoo/filestore"

# 3. Start Odoo
docker compose up -d odoo
```

### Step 3: Verify images are served on the target computer
```powershell
docker compose exec -T odoo sh -c "ls /var/lib/odoo/filestore/icon_native_dev | wc -l"
curl.exe -I http://localhost:8099/web/image/icon.device.brand/1/logo
curl.exe -I http://localhost:8099/web/image/icon.device.model/1/image_512
curl.exe -I http://localhost:8099/web/image/icon.repair.issue/1/image_512
```
With Local filestore selected, image endpoints return `200` with `Content-Type: image/...`.
With R2 signed or public delivery, they return `302` with an R2 `Location` header.
Neither mode should return `404`.

### Replace the shop on a computer that already runs one
Use this instead of Step 2 when the target already has a shop in Docker. It deletes
that shop, so it saves it first. Put `icon_native_dev.dump` and `filestore.tar.gz` in
the project folder and run everything from there, in PowerShell. If you start the
server with `docker-compose.prod.yml` too, add `-f docker-compose.yml -f docker-compose.prod.yml`
after every `docker compose`. If `DB_USER` in `.env` is not `icon_local`, use that name.

**1. Stop Odoo and save the old shop.** Check that both new files are there and are not 0 KB.
```powershell
docker compose stop odoo
docker compose up -d --wait db
cmd /c "docker compose exec -T db pg_dump -U icon_local -Fc icon_native_dev > old_shop.dump"
docker compose run --rm --no-deps --user root -T -v "${PWD}:/backup" --entrypoint sh odoo -c "tar -czf /backup/filestore_old.tar.gz -C /var/lib/odoo/filestore/icon_native_dev ."
```

**2. Get the code that belongs to the new database.** `git reset --hard` deletes changes
that are not committed: go on only when `git status --short` shows no line with `M` or `D`.
```powershell
git status --short
git fetch origin
git switch Redhun
git reset --hard origin/Redhun
```

**3. Set this in `.env`**, so that the two shops do not share their photos:
```
STORAGE_BACKEND=file
```
With one shared R2 bucket and prefix, a photo that is deleted in one shop disappears
from the other a day later. To use R2 on both, leave `STORAGE_BACKEND=` empty and give this
computer a folder of its own, such as `R2_PREFIX=pc2/`.

For testing only, `ICON_OTP_TEST_MODE=1` shows the login codes in the app. Keep it at `0` when
the shop can be reached from the internet, also through frp: with `1` anybody can log in as anybody.

**4. Build Odoo, then replace the database and the filestore.** This deletes the old shop.
```powershell
docker compose build --pull odoo
docker compose exec -T db dropdb -U icon_local --if-exists --force icon_native_dev
docker compose exec -T db createdb -U icon_local icon_native_dev
cmd /c "docker compose exec -T db pg_restore -U icon_local -d icon_native_dev --no-owner < icon_native_dev.dump"
docker compose run --rm --no-deps --user root -T -v "${PWD}:/backup:ro" --entrypoint sh odoo -c "rm -rf /var/lib/odoo/filestore/icon_native_dev && mkdir -p /var/lib/odoo/filestore/icon_native_dev && tar -xzf /backup/filestore.tar.gz -C /var/lib/odoo/filestore/icon_native_dev && chown -R odoo:odoo /var/lib/odoo/filestore"
```

**5. Start it**, wait a minute, open `http://localhost:8099/web/login`, and look at a few products and their photos.
```powershell
docker compose up -d --force-recreate --renew-anon-volumes odoo
```
`--renew-anon-volumes` is needed after every build. The Odoo image keeps `/mnt/extra-addons`
in an unnamed volume, and without this option the new container gets the **old** code back.
The database and the filestore are in named volumes and are not touched.

**To go back to the old shop**, stop Odoo and run step 4 again without the build, with
`old_shop.dump` and `filestore_old.tar.gz` in place of the two files.

## 4. Flutter App Connection
- Android emulator on the same host uses `http://10.0.2.2:8099` (`kDefaultApiUrl`).
- Connecting to Docker on **another computer** on the LAN: set `http://<TARGET-PC-LAN-IP>:8099` in the app (`Account > Server` or login screen), or build with `--dart-define=API_URL=http://<TARGET-PC-LAN-IP>:8099`.
- Ensure Windows Firewall / host firewall on the target computer allows inbound TCP port `8099`.

## 5. Attachment Storage (local disk or Cloudflare R2)
Images are stored on the `icon_odoo_data` volume by default. Leave
`STORAGE_BACKEND=` blank in `.env` to switch between Local filestore and Cloudflare R2
at **Settings > Attachment Storage** without restarting. Set `STORAGE_BACKEND=file` or
`STORAGE_BACKEND=r2` only to lock the choice from the container environment; after
changing it, recreate Odoo with `docker compose up -d --force-recreate odoo`.
Configure the `R2_*` values in `.env` or in Settings. The bucket setup, the
delivery trade-offs, and the cutover and rollback runbooks are in `docs/STORAGE_BACKENDS.md`.

Verify before migrating anything:
```powershell
# Settings > Attachment Storage > Storage settings > "Test connection"
```

## 6. Stop, start, and apply code changes

```powershell
# Stop Odoo and PostgreSQL; keep both database and filestore volumes
docker compose stop
# Start the same containers again
docker compose start
# Or remove the containers and network, while keeping the named volumes
docker compose down
docker compose up -d --wait
```

Run these from the project root. `docker compose down -v` deletes the database and
filestore volumes; do not use it when you want to keep your data.

The Dockerfile copies `addons/icon_mobile` and `docker/odoo.conf` into the image.
For Python code or `docker/odoo.conf` changes that need no module upgrade, rebuild
and recreate Odoo:

```powershell
docker compose up -d --build --force-recreate --renew-anon-volumes odoo
docker compose logs -f --tail=100 odoo
```

If the change adds or changes Odoo models, fields, views, security rules, module
data, or assets, stop Odoo, build the new image, and upgrade the affected module
before serving requests. Replace `icon_storage` with its module name:

```powershell
docker compose stop odoo
docker compose build odoo
docker compose run --rm odoo -d icon_native_dev -u icon_storage --stop-after-init --no-http
docker compose up -d --force-recreate --renew-anon-volumes odoo
```

For an `.env` change only, no image build is needed:

```powershell
docker compose up -d --force-recreate odoo
```

`docker compose restart odoo` restarts the existing container. It does not load a
new image or changed environment values.




Scenario A: Only Python logic or API changes
If your addons are bind-mounted:
docker compose restart odoo


Scenario B: Model, XML, security or field changes
docker compose stop odoo
docker compose run --rm odoo -d icon_native_dev -u icon_storage --stop-after-init --no-http
docker compose up -d odoo


Scenario C: Multiple modules modified
Specify all modified modules, separated by commas.
docker compose stop odoo
docker compose run --rm odoo -d icon_native_dev -u icon_storage,icon_base --stop-after-init --no-http
docker compose up -d odoo


Scenario D: Docker image or dependency changes
docker compose up -d --build odoo



$env:PGPASSWORD = (Get-Content -Raw .local-native\db-password).Trim(); & "C:\Program Files\PostgreSQL\18\bin\pg_dump.exe" -h 127.0.0.1 -p 55440 -U icon_local -Fc -f icon_native_dev.dump icon_native_dev; tar -C .local-native\odoo-data\filestore\icon_native_dev -czf filestore.tar.gz .



docker compose stop odoo; docker compose exec -T db dropdb -U icon_local --if-exists icon_native_dev; docker compose exec -T db createdb -U icon_local icon_native_dev; cmd /c "docker compose exec -T db pg_restore -U icon_local -d icon_native_dev --no-owner < icon_native_dev.dump"; docker compose run --rm --no-deps --user root -T -v "${PWD}:/backup:ro" --entrypoint sh odoo -c "rm -rf /var/lib/odoo/filestore/icon_native_dev && mkdir -p /var/lib/odoo/filestore/icon_native_dev && tar -xzf /backup/filestore.tar.gz -C /var/lib/odoo/filestore/icon_native_dev && chown -R odoo:odoo /var/lib/odoo/filestore"; docker compose up -d odoo