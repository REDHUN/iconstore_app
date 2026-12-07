# Attachment storage: local filestore or Cloudflare R2

Audience: whoever runs the iCON Odoo server.

Every image the apps serve — marketplace photos, catalog and brand images,
banners, avatars — is an `ir.attachment`. By default its bytes sit in the
container's own volume (`/var/lib/odoo/filestore`). This document covers the
second option, **Cloudflare R2**, and how to move between the two.

The addon is `addons/icon_mobile/icon_storage`. Installing it changes nothing on
its own: the backend stays the local filestore until somebody selects otherwise.

## 1. Why move the filestore off the disk

* A PostgreSQL dump does not contain images. Today a move between machines means
  carrying `filestore.tar.gz` alongside the dump (see `docker/README.md`
  section 3). With R2 both machines read the same bucket and only the dump moves.
* A second Odoo container, or a replacement one, sees the same images without a
  shared volume.
* Image bandwidth leaves Odoo. R2 charges nothing for egress.

## 2. What it does not change

* **No application or API URL changes.** `/web/image/...` and
  `/api/v1/market/images/<id>` keep working exactly as they do now. In redirect
  delivery they answer `302` and Cloudflare serves the bytes; the Flutter apps
  follow that without a code change.
* **No attachment is rewritten.** An attachment's `store_fname` stays the
  content-addressed `<ab>/<sha1>` name Odoo already writes, and R2 stores the
  object under the same name behind an optional prefix. Selecting a backend is a
  one-parameter flip.
* **Access control is unchanged** in `signed` and `proxy` delivery. Section 5
  explains the one case where it is not.

## 3. Create the bucket

1. Cloudflare dashboard → **R2** → *Create bucket*. Any region ("automatic" is
   fine); the name goes into `R2_BUCKET`.
2. **R2** → *Manage R2 API Tokens* → *Create API token*:
   * Permission **Object Read & Write**
   * Scope it to **this bucket only**
   * No TTL, or one you will remember to rotate
   Copy the **Access Key ID** and **Secret Access Key** — the secret is shown once.
3. Note your **Account ID** (right-hand column of the R2 page). The S3 endpoint
   is derived from it: `https://<account-id>.r2.cloudflarestorage.com`.
4. CORS: not required for `signed` or `proxy` delivery, nor for `public`
   delivery of images that the apps load as plain images. Add a CORS rule only
   if a browser page starts fetching bucket URLs with `fetch()`/XHR.

## 4. Configure Odoo

Either place works; the environment wins over the database, and the settings page
shows anything fixed by the environment as read-only rather than editing it in
two places.

**Docker** — set these in `.env` (see `.env.example`) and `docker compose up -d`:

```
STORAGE_BACKEND=r2
R2_ACCOUNT_ID=...
R2_BUCKET=icon-prod
R2_ACCESS_KEY_ID=...
R2_SECRET_ACCESS_KEY=...
R2_PREFIX=prod/
R2_DELIVERY=signed
```

**Settings page** — *Settings → Attachment Storage → Storage settings*, system
administrator only. Fill in the bucket and keys, press **Test connection** (it
uploads, downloads and deletes a real probe object and reports the round-trip
time), then **Save**.

`R2_PREFIX` keeps environments apart inside one bucket. Use a different prefix
for staging, or a different bucket.

## 5. Choose how images are delivered

| Mode | What Odoo answers | Bucket | Access control | Use when |
| --- | --- | --- | --- | --- |
| `signed` (default) | `302` to a presigned URL, valid 1 h | private | enforced by Odoo on every request | the normal choice |
| `public` | `302` to a permanent URL on your domain | public | **none after the first request** | you want maximum CDN caching and the images are not sensitive |
| `proxy` | the bytes, from Odoo | private | enforced, identical to local disk | you want no redirects at all |

The honest trade-off in `public`: anyone who has copied an image URL keeps
access to that image even after the ad is removed or hidden, because Cloudflare
answers without asking Odoo. In `signed` the URL stops working within the hour.
Marketplace photos of removed ads are exactly the case that argues for `signed`.

Two details, both deliberate:

* A redirect is cached for less than its signature's lifetime, so a browser
  never holds a redirect to an expired URL.
* **Only images are redirected** by default (`R2_REDIRECT_IMAGES_ONLY`). Asset
  bundles, PDFs and downloads stream through Odoo, because a redirect cannot
  carry the `Content-Disposition` that gives a download its filename.

For `public` delivery, attach a custom domain to the bucket (R2 → bucket →
*Settings* → *Public access* → *Connect domain*) and put it in
`R2_PUBLIC_BASE_URL`. The `*.r2.dev` address works too but is rate-limited by
Cloudflare and not meant for production.

## 6. Move the existing filestore

Nothing is deleted and nothing is overwritten. The job walks distinct object
names, re-hashes every object it reads and compares it with its name (the name
*is* the sha1 of the content), and confirms the written size afterwards.

**From the browser** — *Settings → Attachment Storage → Migrations* → create a
job, direction *Local filestore → Cloudflare R2*, **Start**. Batches then run
back to back in the background, each one its own transaction and each one ending
on a deadline well inside the cron worker's time limit; the page shows progress,
and pausing is safe at any moment because the job resumes from the last object it
handled. Reload the page to see the counters move.

**From the command line** (the whole filestore in one go, which is what a real
cutover wants):

```powershell
cmd /c "docker compose exec -T odoo odoo shell -c /etc/odoo/odoo.conf -d icon_native_dev --no-http < addons\icon_mobile\tools\run_storage_migrate.py"
```

Set `DRY_RUN = True` at the top of that script to verify every object without
writing anything.

Then switch the backend: the **Switch storage to this backend** button on a
finished job, or the settings page. The button refuses while any object failed,
which is the point — a failure means that object is not in the bucket yet.

### Why the switch is not dangerous

Reads fall through to the other backend. An object that has not moved yet is
read from wherever it is, in either direction. So:

* switching before the migration finishes serves every image correctly;
* switching back (`STORAGE_BACKEND=file`, or the settings page) serves every
  image correctly, including the ones written while R2 was selected.

## 7. Rolling back

1. Select **Local filestore** (settings page, or `STORAGE_BACKEND=file`).
   Images keep serving immediately: anything only in the bucket is still read
   from it, as long as the credentials stay configured.
2. To stop depending on R2 at all, run a migration in the other direction
   (*Cloudflare R2 → local filestore*, or `DIRECTION = 'to_filestore'` in the
   script). It downloads and verifies every object that is missing locally.
3. Only then remove the credentials.

## 8. Reclaiming the local disk

A migration into R2 **keeps** the local copy on purpose: it is the rollback path.
Nothing in the product deletes it, so that no button can remove the only copy of
an image. When you are ready:

1. Confirm the bucket holds everything. On a finished job: `Failed = 0`, and
   `Moved + Already there` equals *Distinct objects* on the settings Status tab.
2. Take a backup (`ops/`), including the filestore.
3. Leave the backend on R2 for a few days, with `R2_READ_FALLBACK` on, and watch
   the log for `R2 read failed` or `falling back to the local filestore`.
4. Then clear the volume:

```powershell
docker compose exec -T --user root odoo sh -c "rm -rf /var/lib/odoo/filestore/icon_native_dev/??"
```

Keep `checklist/` and the directory itself. After this, a rollback needs step 2
of section 7 first.

## 9. Housekeeping

* Deleting an attachment does **not** delete the object immediately: several
  attachments can share one sha1. The key is queued (*Settings → Attachment
  Storage → Objects awaiting cleanup*) and a daily job deletes the object 24
  hours later, only if no attachment references that content any more. This
  mirrors Odoo's own filestore collector.
* Uninstalling `icon_storage` puts the backend back on the local filestore and
  logs a warning. Objects that exist only in the bucket are unreadable until the
  addon is reinstalled and a reverse migration is run. **Run the reverse
  migration before uninstalling.**

## 10. Troubleshooting

| Symptom | Cause | Fix |
| --- | --- | --- |
| *Test connection* says `auth` | token lacks Object Read & Write, or is scoped to another bucket | re-create the API token for this bucket |
| *Test connection* says `config` | account id, bucket or keys missing | fill them in; check `env_locked` on the page, the value may come from `.env` |
| *Test connection* says `not_found` on upload | the bucket name does not exist on this account | check `R2_BUCKET` |
| Images become placeholder images | the object is in neither backend | check the migration's failures; `R2_READ_FALLBACK` must be on |
| `R2 write failed ... falling back to the local filestore` in the log | R2 was unreachable during an upload | the bytes were kept on local disk, nothing was lost; migrate again once R2 is back |
| Images load but slowly | `proxy` delivery, or `redirect_images_only` with a non-image mimetype | use `signed` delivery |
| A removed ad's photo still loads | `public` delivery | switch to `signed`; see section 5 |

## 11. What has been verified, and what has not

Verified by automated test (93 tests, `addons/icon_mobile/icon_storage/tests`):
the SigV4 signing against the AWS test suite's published `get-vanilla` case,
writes, reads, read fall-through in both directions, all three delivery modes,
the redirect's cache lifetime against its signature, deduplication, deletion and
garbage collection, and the migration — resumability, verification, failure
handling, retry and the reverse direction — against a bucket that lives in a
dictionary. Delivery is also checked through Odoo's real HTTP stack on
`/web/image/<id>`: proxy returns the bytes, `signed` and `public` each return a
302 with the right `Location` and cache lifetime.

### First contact with the real service, 2026-12-07

Pressing **Test connection** against a real bucket for the first time found two
things the dictionary bucket could not:

* A `NameError` in the signing path — the request transport was the one part of
  the client no test executed, because the signing tests call the maths directly
  and every other test replaces the whole client. Fixed, and covered now by 13
  tests that drive the real client against a stub transport.
* R2 then answered `403 SignatureDoesNotMatch`. The client now explains such a
  403 instead of quoting it: it compares the string R2 says it signed with the
  one we signed. If they match, only the secret can differ and it says so; if
  they differ, the request was canonicalised differently and it prints both.

Credentials are also stripped of pasted whitespace now — a trailing newline in a
copied secret produces exactly the same 403 as a wrong key.

Once the credentials were corrected, the whole conversation with Cloudflare was
confirmed end to end against the real bucket: PUT, HEAD, GET, LIST, DELETE, and a
presigned GET fetched with no credentials at all. A custom domain is still
untried, because none is configured.

### What the first real migration found, 2026-12-07

Starting the first migration over 5,172 real objects found two faults that no
amount of dictionary-bucket testing would have produced, because both are about
the cron worker rather than about storage.

* **A cron cannot switch itself off.** `ir.cron.write()` takes a lock on the row
  it is executing, so the job's own `_finish()` raised *"This cron task is
  currently being executed and may not be modified"* — and because that is a
  `UserError`, it rolled back the entire batch with it. The job therefore never
  reached `done`, and, since the worker took only the lowest-numbered running
  job, that one stuck job consumed every tick and starved every later one. The
  worker is now permanently enabled (its body is one indexed query when nothing
  is running) and a job asks for its next turn with `_trigger()`, which inserts a
  row rather than writing to the cron.
* **A batch must end on a clock, not on a count.** Odoo does not simply abandon a
  cron thread that overruns `limit_time_real_cron`; it reloads the whole server.
  A batch of 500 objects cannot finish 500 round trips to R2 inside 120 seconds,
  so the server restarted every two minutes, each restart rolling the batch back
  to the same cursor: a migration that sat at 0% indefinitely while bouncing the
  service. Every batch now carries a deadline of half the worker's limit, stops
  at whatever key it has reached, commits that cursor, and queues the next batch.

A third fault followed from the second: those abandoned batches had already sent
their uploads, because an HTTP PUT is not part of the transaction that is rolled
back. The objects were therefore genuinely in R2 and correctly skipped on the next
run -- but "the name exists" is weaker than "the right bytes are there", and an
upload interrupted halfway would be skipped forever. A skip now also compares the
remote length with the local bytes it already holds, and re-uploads on a mismatch.

All three are covered by tests, and each was confirmed to fail its test when the
fix is removed.
