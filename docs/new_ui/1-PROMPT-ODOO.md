# Prompt: Odoo side

Open your coding tool in `D:\development\oodo\icon_mobile_phone_marketplace` and paste everything below the line.

---

You are updating the Odoo 19 backend of iCON Store so the Flutter app can show a new design. The app is already server-driven: `icon_home_builder` sends the home page and `icon_mobile_api` sends products, exchange and orders. Extend what is there. Do not rebuild it.

Read these first:
- `docs/new_ui/DESIGN-SPEC.md` and the pictures in `docs/new_ui/reference/`
- `docs/DYNAMIC_HOME_BUILDER.md`
- `addons/icon_mobile/icon_home_builder/models/home_constants.py`, `home_serializer.py`, `icon_home_section.py`, `icon_home_layout.py`
- `addons/icon_mobile/icon_mobile_api/controllers/base.py` and `customer.py`

## Safety rules

1. If `git status` shows uncommitted changes, stop and ask me to commit them. Then work on a new branch, `feature/new-ui-backend`.
2. Work on a test database, never `icon_native_dev` directly. `docs/TEST_REPORT.md` shows how `icon_admin_test` is used. Ask me before you touch any other database.
3. Never publish a home layout. Prepare drafts. I will check and publish them.
4. Do not open or print `.env`, database dumps or service account keys.
5. Do not change prices, stock, orders or product data.
6. Only **add** to API responses. Never rename or remove a field, because older app versions are still in use.
7. The code explains its reasons in comments. Read them before changing a line, and keep that style.

## Task 1: display styles for existing sections

`to_snapshot_dict()` already merges `config_json` into `config`, so these values can reach the app without a new field. Support this key and check its value:

| Section type | `display_style` | Result in the app |
|---|---|---|
| `banner_carousel` | `hero_card` | Portrait card with title, text and button below it |
| `brand_grid` | `rail` | One row of round logos |
| `budget_grid` | `steps` | Four rising steps |
| `mixed_category_grid` | `feature` | One tall tile and two short tiles with full pictures |

- Reject an unknown `display_style` in `_check_section_validity`, with a clear message.
- With no `display_style`, everything stays exactly as it is today.
- For `hero_card`, send the banner picture as `image_1024`. `_serialize_banner` uses `image_512` for text banners, and that is too soft for this card.
- Add `image_fit` (`cover` or `contain`, default `cover`) to `icon.store.banner`, and send it in the banner data. Portrait pictures use `cover`. A phone on a plain background uses `contain`.
- In the media library, recommend 1000 x 1200 for hero cards.

## Task 2: two new section types

**`quality_checks`** (the "50+ checks before it's yours" block)
- Section title and subtitle, one picture (section image or media), and 2 to 6 items. Item title is the tab name ("Cameras"). Item subtitle is the sentence.
- Point positions come from `config_json`: `{"points": [[0.22, 0.14], [0.65, 0.54], [0.23, 0.65], [0.88, 0.35]]}`. Each value is a share of the picture from 0 to 1. Check that there is one point per item.
- `cta_label` in `config_json`, with the section's own action.

**`service_links`** (the "More from iCON" block)
- The first item is the large card: title, subtitle, `cta_label`, picture, action.
- The other items are small tiles: title, subtitle, `icon_name`, action.

Register both types everywhere a type is listed:
- `SECTION_TYPES` in `home_constants.py`
- `data/icon_home_section_type_data.xml` (`noupdate` is on, but new records are still created on upgrade)
- `home_serializer.py`: a branch for each type, and `DRAWN_FROM_ITEMS`
- `static/src/section_preview/section_rules.js`: `FAMILIES` and `NEEDS_ITEMS`
- `section_sketch.js` and `.xml`, `static/src/preview/home_preview.xml`, `static/src/studio/`
- `views/icon_home_section_views.xml`, so only useful fields show
- the restore code in `icon_home_layout.py`, so an older version restores correctly
- tests that list the types: `test_section_types.py`, `test_home_builder.py`, `test_home_builder_regressions.py`

Old app versions skip types they do not know, so this is safe for them.

Note: the Flutter app also has a `renewed_panel` section that Odoo does not offer. Do not add it. The new design does not use it.

## Task 3: card colours

Add to `icon.device.brand`:
- `app_tint`: hex colour, checked with `validate_hex_color`-style rules
- `app_glow`: one of `orange`, `lilac`, `green`, `coral`, `mint`, or empty

Show both on the brand form. Starting values, set only where the field is empty:

| Brand | Tint | Glow |
|---|---|---|
| Apple | #FBE8DB | orange |
| Samsung | #E4E7F6 | lilac |
| OnePlus | #DFEDE2 | green |
| Oppo | #FBE3DC | coral |
| Vivo, Google | #DDF0EE | mint |

Send `card_tint` and `glow` on every product card. Both `ser_product_card` and the `else` part of `serialize_product` build cards, so change both. In `mixed_category_grid` items, send `glow` when the item has a brand, or its category has exactly one brand. Keep the item's own `bg_color`. Avoid extra queries: these lists already prefetch.

## Task 4: say whether a photo has a transparent background

The product page puts the phone on navy. A photo with a white background would show as a white box, so the app must know which kind it has.

- Add a stored, computed boolean for the main photo of `product.template`, for the variant photo of `product.product`, and for extra photos in `product.image`. It is true when all four corners are fully transparent.
- On product cards, add `image_is_cutout`.
- In `GET /shop/products/<id>`, add `gallery` to the product and to every variant: `[{"url": "...", "cutout": true}]`, in the same order as `images`. Keep `images`.
- A picture that cannot be read counts as false. It must never stop a save or an upgrade.

## Task 5: "Notify me" for sold-out phones

Add a model `icon.stock.alert` in `icon_mobile_api`: customer (`res.partner`), variant (`product.product`), state (`waiting`, `notified`, `cancelled`), date notified. One waiting alert per customer and variant, enforced in the database.

| Endpoint | What it does |
|---|---|
| `POST /shop/stock-alerts` with `product_id` | Create it. Asking twice returns the same alert, not an error |
| `GET /shop/stock-alerts` | The variant ids this customer is waiting for |
| `POST /shop/stock-alerts/<product_id>/cancel` | Cancel it |

- Use `@api_route(..., login=True, app='customer')`. A customer can only see and change their own alerts.
- Accept only a published, sellable store phone. If it is in stock, return error code `in_stock`.
- A scheduled action runs every 15 minutes. It uses the same `free_qty` rule as `_serialize_variant`, so the message and the product page agree. Send with `icon.mobile.notification.notify()` and pass the product template as the record. Mark the alert `notified` so each customer gets one message.
- Staff get a simple list grouped by phone, so the shop can see what to restock. Follow the existing access rules for staff and managers.
- Title: "Back in stock". Text: "{phone} is available again."

## Task 6: real phone photos in Exchange

The exchange list shows blank black phones. The reason: `tools/load_real_catalog.py` put the dark front-only pictures from `tools/phone_images` on device models, and on some store products. `tools/import_gsmarena_catalog.py` only fills models that have **no** picture, so the photos in `tools/catalog_images` were never used for them.

Write `tools/replace_silhouette_images.py`:
- The affected phones are the keys in `tools/phone_images/credits.json`. Their brand and name are in `PHONES` in `tools/real_catalog_data.py`.
- Replace a picture only if it is still one of those dark pictures. Odoo re-encodes uploads, so compare the pixels, not the file. Never replace a photo that staff uploaded.
- Check store products as well as device models. If a product keeps the dark picture, `_sync_device_model_image` copies it back to the model.
- Find the new picture through `tools/gsmarena_catalog.json`, matching brand and model name exactly. List what it could not match. Do not guess.
- By default only print what would change. Save only with `--apply`. Do not run `--apply` until I say so.

**Also check the buyback prices.** The note at the top of `tools/real_catalog_data.py` says its buyback and refurbished prices are only illustrative, to be replaced before going live. Print a list of variants whose `buyback_base_price` still equals that sample price. Do not change any price. The new exchange screen shows "Get up to" in large type, so I need to confirm these first.

`tools/brand_logos/nothing.png` is cropped at the edges. `docs/new_ui/assets-odoo/logos/nothing_temporary.png` is a stopgap. Do not upload it unless I ask.

## Task 7: draft home layouts

Write `tools/build_new_home_drafts.py`. It fills the draft of `store_home` and `store_home_renewed`, using pictures from `docs/new_ui/assets-odoo/`.

- Print the changes first. Save only with `--apply`.
- Do not delete current sections. Switch them off, so nothing is lost.
- Running it twice must not make duplicates.
- Do not call the publish action.

| Section | Type | Content | `store_home` | `store_home_renewed` |
|---|---|---|---|---|
| Hero | `banner_carousel`, `hero_card` | 3 banners per tab, texts below | 10 | 10 |
| Shop by Brand | `brand_grid`, `rail` | published brands | 20 | 30 |
| Just Landed / Newly Renewed | `product_carousel` | New Arrivals collection | 30 | 40 |
| Shop by Category | `mixed_category_grid`, `row_pattern` [2, 3] | iPhones, Galaxy, OnePlus, Galaxy A, OPPO | 40 | 60 |
| Shop by Budget | `budget_grid`, `steps` | Under ₹10k, ₹10k to ₹20k, ₹20k to ₹35k, Above ₹35k | 50 | 70 |
| Find Your Kind of Phone | `mixed_category_grid`, `feature` | Camera, Battery, Gaming | 60 | 80 |
| Trust | `trust_benefits` | the current items | 70 | 20 |
| 50+ checks | `quality_checks` | 4 items | 80 | 50 |
| More from iCON | `service_links` | Sell, Repair, Market | 90 | 90 |

For budget steps, `title` is the amount ("₹10k") and `subtitle` is the small word above it ("Under"). Colours, light to dark: #EDF0F6, #D9E1F1, #3D578F, #17294D. White text on the last two.

Hero texts:

| Picture | Fit | Title | Text | Button |
|---|---|---|---|---|
| `new_1_look_closer` | cover | Look closer | The new flagships are here. | Shop now |
| `new_2_warmer_finish` | cover | A warmer finish | See this season's new colours. | See colours |
| `new_3_find_your_next_phone` | contain, #FFFFFF | Find your next phone | Apple, Samsung, OnePlus and more. | Browse phones |
| `renewed_1_look_closer` | cover | Look closer | Tested, certified, renewed. | Shop Renewed |
| `renewed_2_covered_12_months` | cover | Covered for 12 months | Every Renewed phone has a warranty. | See what's covered |
| `renewed_3_quality_checks` | contain, #FFFFFF | 50+ quality checks | And a 7-day replacement if you need it. | How we check |

50+ checks items: Cameras, "Every lens is tested for focus and clarity." Screen, "We look for marks and dead pixels, and test touch across the whole screen." Battery, "Battery health is measured before a phone is approved." Buttons, "Every button, port and speaker is tested."

These texts are drafts. Compare the claims (12 months, 7 days, 50+ checks) with the store's current trust items and warranty settings. If they disagree, use the store's values and tell me.

Camera, Battery and Gaming need somewhere to go. If no fitting collection exists, leave the action empty and list it for me. Do not send people to a wrong list.

## Finish

- Raise the version of each changed module, and add migrations only where needed.
- Test: each display style, both new types (create, preview, publish, restore), an old layout that has none of this, cutout detection, card fields on both tabs, stock alerts (duplicate, wrong customer, in stock, one message only), and the two scripts in print-only mode.
- Run the tests for the modules you changed, with the command style in `docs/TEST_REPORT.md`.
- Update `docs/DYNAMIC_HOME_BUILDER.md` and `docs/CHANGELOG.md`.

Then report: files changed, new API fields with one example response each, test results including anything that failed, the commands I need to run, and open questions.

Start by reading, then show me a short plan. Wait for my yes before you write code.
