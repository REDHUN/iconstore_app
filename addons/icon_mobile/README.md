# iCON Mobile Store — Odoo 19 Community

A platform for reselling and repairing phones: **sell your old phone**, **buy certified refurbished phones**
and **book phone repairs**. It runs on Odoo 19 Community. The Flutter mobile app comes in phase 2.

## Modules

| Module | What it does |
|---|---|
| `icon_base` | Device catalog (brand → model → RAM/storage variant, specs, launch price), store locations, security groups (`Staff / Technician`, `Store Manager`), shared website styles and building blocks, shared controller helpers |
| `icon_buyback` | **Sell phone**: condition questionnaire (% or fixed deductions), instant quote, doorstep pickup / store drop booking, agent assignment, inspection re-pricing, IMEI capture, purchase order + serial-tracked "Used <model>" product with IMEI pre-filled on the receipt, UPI / bank / cash payout, confirmation email, portal `/my/sell-requests` |
| `icon_repair` | **Repair**: issues with service products, price list per model + issue + part quality, booking (doorstep / pickup & drop / store), technician calendar, quotation (sale order), link to a standard Repair Order for spare parts, warranty end date, confirmation email, portal `/my/repairs` |
| `icon_refurb` | **Buy refurbished**: refurbished flag on products, Condition (Fair/Good/Excellent) / Storage / Colour attributes, warranty and "save X% vs new", specs on the product page, IMEI units (`stock.lot`) with grade, battery health and a 15-point QC checklist, landing page `/buy-refurbished-phones` |
| `icon_website` | Homepage, main menu (Sell Phone, Buy Refurbished, Repair, Stores), store locator `/stores` |
| `icon_store` | Meta module: installs all of the above plus `l10n_in` (GST) and `payment_razorpay` (UPI, cards, EMI) |

## Website URLs

| URL | Page |
|---|---|
| `/` | Homepage |
| `/sell-phone` | Sell: search / brand → model → variant → condition → quote → pickup booking |
| `/buy-refurbished-phones` | Refurbished landing page (the shop itself is `/shop`) |
| `/repair` | Repair: brand → model → issues → schedule |
| `/stores` | Store locator |
| `/my/sell-requests`, `/my/repairs` | Customer portal tracking |

## Installation

1. Add the folder to `addons_path` in `odoo19.conf`:
   ```
   addons_path = /home/pravilal/odoo19/odoo/addons,/home/pravilal/odoo19/addons,/home/pravilal/odoo19/icon_mobile
   ```
2. Restart Odoo, update the Apps list and install **iCON Mobile Store (All-in-one)** (`icon_store`).
   Or from the command line:
   ```
   ./odoo-bin -c odoo19.conf -d <db> -i icon_store
   ```
   Add `--with-demo` on a fresh test database to load sample models, prices, stores and refurbished listings.

## Go-live configuration

1. **Company**: set the country to India, GSTIN and address. Currency INR. The Indian chart of accounts is applied by `l10n_in`.
2. **Website**: Website → Configuration → Settings: upload the logo and set the domain.
3. **Payments**: Website → Configuration → Payment Providers → Razorpay: enter the Key ID / Key Secret / Webhook secret and publish it.
4. **Outgoing email server**: needed for the booking confirmation emails.
5. **Users**: give staff the *iCON Store → Staff / Technician* group and managers *Store Manager*.
6. **Catalog**: iCON Store → Catalog: add device models with photos, variants with **Max Buyback Price**, and repair prices.
7. **Buyback rules**: iCON Store → Configuration → Condition Questions: tune the deductions.
8. **Refurbished stock**: create a product per model (Refurbished Phones menu), set the condition/storage price extras,
   receive units with their IMEI as the serial number, run QC on each unit.

## Pricing logic (sell phone)

`offer = max_price × (1 − Σ % deductions) − Σ fixed deductions`, rounded **down** to the nearest ₹10.
The total % deduction is capped at 90 %. A negative deduction is a bonus (e.g. a valid warranty bill).
The quote is saved on the request. At inspection the agent records the actual condition, and the price is recomputed into
`final_price`.

## Phase 2 — mobile app (next)

* `icon_mobile_api`: JSON REST endpoints (OTP/login, catalog, quote, bookings, tracking, cart/checkout, push tokens)
* Flutter customer app (Android first) using those endpoints
* Optional staff app for pickup agents / technicians

## Real phone catalog & photos (`tools/`)

| File | Purpose |
|---|---|
| `tools/real_catalog_data.py` | 39 real phones (India): specs, launch MRP, RAM/storage variants, buyback prices, refurbished prices, colours. **Buyback/refurbished prices are illustrative - set your own.** |
| `tools/fetch_phone_images.py` | Downloads freely-licensed photos from Wikipedia / Wikimedia Commons into `tools/phone_images/` and writes `credits.json` (author + licence per photo) |
| `tools/load_real_catalog.py` | Loads catalog, photos, repair prices, refurbished listings (+ optional sample IMEI stock) into a database. Safe to re-run. |

```
python3 -I tools/fetch_phone_images.py "$PWD/tools" "$PWD/tools/phone_images"
ICON_TOOLS_DIR=$PWD/tools ICON_SAMPLE_STOCK=0 ../odoo-bin shell -c ../odoo19.conf -d <db> \
    --addons-path=../odoo/addons,../addons,$PWD < tools/load_real_catalog.py
```

Photo licences are mostly CC BY / CC BY-SA: if you keep them on the public site, show the credits from
`tools/phone_images/credits.json` (e.g. on an "Image credits" page). Best for production: your own photos of your stock.

### Demo activity (test databases only)
`tools/load_demo_activity.py` adds demo customers, sell requests, repairs, shop orders and notifications for trying the
app (customer login `9876500001`, staff login `9123456789`). Run it after `load_real_catalog.py`, the same way.
Never run it on the production database.
