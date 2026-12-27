# Mobile API regression harness

`api_regression.py` drives the iCON mobile REST API over real HTTP and records,
for every call, the status code and the response **structure** — every key,
nested, with each value replaced by its type. It never records a value, so the
recordings carry no customer data and no tokens.

The point is comparison. Run it against two databases and diff the recordings:
identical output proves that a change altered neither the endpoints nor the
shapes the Flutter apps parse.

## Running it

```powershell
# serve the database under test on its own port, with its own db filter
& "$odoo\python\python.exe" "$odoo\server\odoo-bin" -c .local-native\odoo.conf `
   -d <database> --db_port 55440 --db-filter="^<database>$" --http-port 8097 `
   --logfile serve.log
```

```powershell
& "$odoo\python\python.exe" -I ops\testing\api_regression.py `
   http://127.0.0.1:8097 out.json '<staff password>'
```

It prints the number of endpoints exercised and any call whose status was not
the expected one. A clean run is `unexpected results : 0` with no notes.

Then:

```python
import json
a = json.load(open('without.json'))['results']
b = json.load(open('with.json'))['results']
print([k for k in set(a) | set(b) if a.get(k) != b.get(k)])
```

## The two recordings here

| File | Database |
| --- | --- |
| `api_recording_without_icon_admin.json` | a restored copy of production with `icon_admin` uninstalled |
| `api_recording_with_icon_admin.json` | the same data with `icon_admin` installed |

56 calls each, zero differences. `docs/TEST_REPORT.md` section 3 lists what the
calls cover.

## Notes

* It needs a staff login whose password you know, passed as the third argument.
  Set one on the **copy** you are testing, never on the live database, and do
  not write the password into a file.
* It mutates a little data (registers a device, saves a listing, logs out, and
  consumes an OTP), so run it on a copy.
* OTP login only works while `icon_mobile_api.otp_test_mode` is `1` and the server
  runs with `ICON_OTP_TEST_MODE=1`, which `Start-IconNative.ps1` sets. The harness says so in its notes
  if it is off.
* Endpoints are rate-limited to one OTP request per phone per 30 seconds, so
  two runs against the same database in quick succession will note a skipped
  customer flow.
