# iCON Store — Dynamic Home Page Builder & Home Screen Upgrade

## 1. Architecture Overview

The iCON Store customer home screen uses a **controlled Server-Driven UI (SDUI)** architecture built on top of the existing Odoo backend (`icon_home_builder` extending `icon_mobile_api` and `icon_admin`) and the existing Flutter MVVM architecture (`Provider` + `GetIt` + `ShopRepository` + `ShopViewModel` + `ShopScreen`).

- **Odoo (`addons/icon_mobile/icon_home_builder`)**: Stores draft layouts, sections, section items, dynamic/manual product collections, promotional campaigns, media assets, and immutable published layout snapshots (`icon.home.layout.version`).
- **Flutter (`mobile/icon_app/icon_app/icon_customer/lib/screens/shop/`)**: Renders published configurations using a centralized, type-safe section registry (`HomeSectionRenderer`) mapped to predefined native Flutter widgets. No arbitrary code is downloaded or executed; unknown section types are skipped safely.
- **Backward compatibility**: `/api/v1/shop/home` remains intact for older app versions, and `ShopViewModel` falls back cleanly to `/api/v1/shop/home` if `/api/v1/home` is unavailable.

---

## 2. Odoo Module Installation & Upgrade

1. Ensure `icon_base`, `icon_refurb`, `icon_mobile_api`, `icon_admin`, and `sale_management` are installed.
2. Install `icon_home_builder`:
   ```powershell
   & "C:\Program Files\Odoo 19.0.20261203\python\python.exe" "C:\Program Files\Odoo 19.0.20261203\server\odoo-bin" `
     -c ".local-native\odoo.conf" -d icon_native_dev --db_port 55440 -i icon_home_builder --stop-after-init
   ```
3. To upgrade after code changes:
   ```powershell
   & "C:\Program Files\Odoo 19.0.20261203\python\python.exe" "C:\Program Files\Odoo 19.0.20261203\server\odoo-bin" `
     -c ".local-native\odoo.conf" -d icon_native_dev --db_port 55440 -u icon_home_builder --stop-after-init
   ```
4. Restart the Odoo service so HTTP routes and assets are loaded.

### Database Migration Details
- Installing `icon_home_builder` adds tables for `icon_home_layout`, `icon_home_layout_version`, `icon_home_section`, `icon_home_section_item`, `icon_product_collection`, `icon_product_collection_line`, `icon_home_campaign`, and `icon_home_media`, and adds optional columns on `icon_store_banner` (`placement`, `media_id`, `starting_price`, `collection_id`, `min_price`, `max_price`, `phone_type`, `search_query`, `app_screen`).
- No existing product, category, brand, order, buyback, or repair records are altered or deleted.
- Initial seed data (`data/icon_home_builder_data.xml`) creates default collections, an initial `store_home` layout, and publishes **v1** automatically.

---

## 3. REST API Documentation

All responses use the existing iCON envelope: `{"ok": true, "data": ...}` or `{"ok": false, "error": {"code": ..., "message": ...}}`.

### `GET /api/v1/home`
Returns the currently published layout snapshot hydrated with live prices, stock, brand logos, category assets, and active campaigns.
- **Query params**: `platform` (`all` | `android` | `ios` | `web`), `app_version` (e.g. `1.0.0`), `layout_key` (default `store_home`).
- **Response fields**: `schema_version`, `layout_version`, `layout_key`, `platform`, `min_app_version`, `server_time`, `cache_ttl`, `upgrade_recommended`, `sections[]`.
- **Security**: Only reads `layout.active_version_id`; draft sections and unpublished products are never returned.

### `GET /api/v1/home/version`
Lightweight cache-validation endpoint returning `schema_version`, `layout_version`, `layout_key`, `min_app_version`, `cache_ttl`, `published_date`, and `server_time`.

### What a home section may carry since `icon_home_builder` 19.0.1.6.0
Everything here is additional. No field was renamed or removed, and an older app ignores what it does not know.

- **`config.display_style`** — a second way to draw a kind of section (see section 5). Absent on every other section.
- **Banners**: `image_fit` (`cover` | `contain`). With `display_style: hero_card` the picture is sent as `image_1024` instead of `image_512`.
- **`mixed_category_grid` items**: `glow` (`orange` | `lilac` | `green` | `coral` | `mint` | `null`), when the tile is about one brand.
- **Product cards**, here and in `/shop/*`: `card_tint` (hex or `null`), `glow`, and `image_is_cutout` (the photo has a transparent background).

### `GET /api/v1/shop/products/<id>` (Extended)
`gallery` on the product and on every variant: `[{"url": "...", "cutout": true}]`, in the order of `images`, which is still sent.

### Back-in-stock alerts (customer login required)
| Endpoint | Answer |
| --- | --- |
| `POST /api/v1/shop/stock-alerts` with `product_id` (a **variant**) | `{id, product_id, template_id, state, created_at}`. Asking twice returns the same alert. `in_stock` if it can be bought now, `not_found` if it is not a published store phone |
| `GET /api/v1/shop/stock-alerts` | `{"product_ids": [...]}`, the variants this customer waits for |
| `POST /api/v1/shop/stock-alerts/<product_id>/cancel` | `{product_id, state}`. Not an error when there is nothing to cancel |

A scheduled action checks every 15 minutes and sends each customer one message per phone. Staff see who is waiting under **Inventory → Customers Waiting**.

### `GET /api/v1/collections`
Lists published `icon.product.collection` definitions with `id`, `name`, `code`, `subtitle`, `collection_type`, `auto_preset`, `sort_by`, and `product_count`.

### `GET /api/v1/collections/<id>/products`
Paginated products for a published collection.
- **Query params**: `page` (default `1`), `limit` (default `20`, max `50`), `brand_id`, `phone_type` (`new` | `used` | `refurbished`), `min_price`, `max_price`, `sort` (`latest` | `price_asc` | `price_desc` | `discount` | `best_selling` | `popularity` | `rating` | `manual`).

### `GET /api/v1/home/sections/<id>/products`
Paginated products for a section inside the currently published layout version.

### `GET /api/v1/shop/products` (Extended)
Supports all existing parameters plus `collection_id`, `min_price`, `max_price`, and `sort=discount`.

---

## 4. Home Page Builder Administration Guide

Open **iCON Store → App Management → Home Page Studio** (Store Managers and Business Administrators).
The studio is where the page is built. It has three parts: the sections, the settings of the chosen one, and
the phone.

- **Choose** a section in the list, or click it on the phone. The phone moves to it and marks it.
- **Edit**: words, look and switches appear on the phone while you type. Pictures, phones and items appear once
  they are saved. **Save** and **Undo** are above the settings. Choosing another section saves the open one first,
  and stays where it is if something required is missing.
- **Order**: drag a row up or down. The eye shows or hides a section. The **⋯** menu duplicates or deletes it.
- **Add a section** opens a gallery with a drawing and a short description of every kind.
- **To fix**: a section that customers would not see says why in its row, for example "has no phones to show".
- **Preview** opens the page on a large phone. On narrow windows, where there is no room for the third column, it is
  the only phone.
- **Publish to app** first lists the sections that will not be shown, then asks. Until then customers keep the page
  they have. The label beside the page name says "Not published yet" or "Customers see this".

The phone is drawn from the same payload the app receives, but it is a drawing: fonts and spacing differ a little
from a real device, and "Recommended for You" cannot know the customer.

The gear in the studio opens the page's own form, for the things that are not needed every day:
- **Earlier versions**: click **Restore** to go back to an earlier version, without affecting orders, inventory, or
  catalog data. Restore **publishes** that version and **deletes** every section it does not contain, including
  ones that are switched off.
- **Settings**: where the page appears, how fast changes reach customers, and the tidy-up actions **Check for
  problems**, **Remove duplicates**, **Back to draft** and **Retire this page**. Each says what it does.

---

## 5. Supported Section Types & Card Styles

### Supported Section Types
1. `announcement_strip` — Configurable top notice strip with icon, colors, and tap navigation.
2. `search_bar` — Optional inline search bar section.
3. `banner_carousel` — Auto-scrolling (pauses when app is inactive), swipeable hero carousel with pagination dots.
4. `product_carousel` — Horizontal product rail with title, subtitle, View All, card style, and next-card peek.
5. `product_grid` — Configurable multi-column product grid.
6. `mixed_category_grid` — Pastel category grid supporting mixed row arrangements (e.g., `[2, 3]` — 2 large tiles + 3 small tiles).
7. `promotional_strip` — Wide promotional banner strip between sections.
8. `large_promo_banner` — Full-bleed artwork or structured banner with badge, headline, subtitle, starting price, gradient, and CTA.
9. `budget_grid` — Price-bracket shopping cards opening `ProductListScreen` with price filters.
10. `featured_product` — Highlighted horizontal product offer card.
11. `brand_grid` — Multi-column brand tiles with logos and brand-filtered navigation.
12. `video_carousel` — Lazy video product carousel initializing video playback only on user tap.
13. `countdown_sale` — Server-time-synced flash sale countdown banner and product rail; automatically hides on expiry.
14. `recently_viewed` — Local browsing history rail.
15. `recommended_products` — Rule-based recommendations from real published store products.
16. `trust_benefits` — Genuine iCON Store warranty/QC/replacement/delivery reassurance strip.
17. `spacer_divider` — Configurable vertical spacing and optional hairline divider.
18. `quality_checks` — One phone picture with a point on it for each check. Two to six items: the title is the tab, the subtitle is the sentence. Needs a section picture and, under Advanced, one point per item in the same order, as `[across, down]` shares of the picture from 0 to 1: `{"points": [[0.22, 0.14], [0.65, 0.54]], "cta_label": "See all checks"}`. The button uses the section's own action.
19. `service_links` — The first item is a large card with picture and button; the rest are small tiles with an icon.

An app too old to know a type leaves it out.

### Display Styles
Set in **Advanced JSON Config**, for example `{"display_style": "rail"}`. Without it the section looks as it always did. A style the section cannot have is refused when you save.

| Section type | `display_style` | Result in the app |
| --- | --- | --- |
| `banner_carousel` | `hero_card` | Portrait card with title, text and button below it |
| `brand_grid` | `rail` | One row of round logos |
| `budget_grid` | `steps` | One panel with four rising steps and a phone on each. Item title is the amount ("₹10k", "₹10–20k"), subtitle the small word above it ("Under", "Between"). Two to five items; the app draws the phones |
| `mixed_category_grid` | `feature` | One tall tile and two short ones with full pictures |

Give banners made for `hero_card` the placement **Hero Card (portrait)**. Any other published banner also appears on the classic `/shop/home`, even while your layout is still a draft.

**Ranked Product List** needs no style. On a page that opens with the new hero the app draws it as one large card and numbered rows, with sold-out phones last. Each phone carries `sales_rank`, its place by units sold in confirmed orders among the phones of that tab, or null when none were sold. The app writes "No. 1 best seller" from that field and never from the order of the list.

### Preparing the new design
`tools/build_new_home_drafts.py` adds the new sections to `store_home` and `store_home_renewed` and switches the present ones off. It prints what it would do, saves only with `--apply`, and never publishes.

With `--only-hero` it adds the hero alone, in front of everything, and switches off only the ordinary banner the hero takes the place of. Running it later without that option brings the rest of the new page.

With `--only-kinds` it adds "Find Your Kind of Phone" alone, directly after the active Shop by Budget section (last, if there is none), and switches nothing off. Its three tiles open the collections `kind_camera`, `kind_battery` and `kind_gaming`:

1. `tools/build_kind_collections.py --apply` makes the three, empty. It never changes one that is there. It also prints the published phones with their camera, battery and processor, to choose from.
2. Add the phones by hand in **Product Collections**, under Selected Products. Each tab shows only its own kind, so add Brand New and iCON Renewed phones to each.
3. Run the draft tool. A tile whose collection has no phone for a tab is left out on that tab, and with fewer than two tiles the section is not added there.

With `--only-budget` it adds the new Shop by Budget alone, in the place of the present one, which is switched off.

A full run that adds at least one section switches the old ones off. One that adds nothing switches nothing off.

**Check for problems** warns when a tile opens a collection that is not published or has no phones for that tab. It does not stop you from publishing.

### Supported Product Card Styles
- `standard`, `compact`, `discount`, `premium`, `horizontal`, `featured`, `video`.
- Unavailable product attributes (storage, RAM, battery health, rating, warranty, discount) are hidden automatically; no fake data is ever displayed.

---

## 6. Media Upload Guidelines

Manage assets in **App Management → Media Library** (`icon.home.media`):
- **Supported formats**: PNG (transparent supported), JPEG, WebP, GIF.
- **Max size**: 5 MB per asset.
- **Recommended dimensions**:
  - Hero banner / Large promo banner: `1200 × 600 px` (2:1)
  - Hero card: `1000 × 1200 px` (5:6, portrait)
  - Promotional strip: `1200 × 200 px` (6:1)
  - Category tile: `600 × 600 px` (1:1)
  - Budget card: `600 × 360 px` (5:3)
  - Product image: `800 × 800 px` (1:1)
- **Deletion protection**: Shared media referenced by banners, sections, section items, or published layout versions cannot be deleted until unlinked.
- **Storage backend**: Uses Odoo's active `ir.attachment` backend (local filestore or Cloudflare R2 via `icon_storage`).

---

## 7. Backup Location & Rollback Procedure

### Verified Pre-Upgrade Backup
- **Backup directory**: `D:\iCON_Backups\pre_dynamic_home_builder_20261208_004858`
- **Database dump**: `D:\iCON_Backups\pre_dynamic_home_builder_20261208_004858\database\icon_native_dev.dump`
- **Verification**: Passed 18/18 checks in `Verify-IconBackup.ps1` (including isolated restore into a temporary PostgreSQL database and filestore attachment sampling).
- **Git branch**: `feature/dynamic-home-builder` (with uncommitted pre-existing diff preserved and archived in `source\uncommitted_changes.patch`).

### Rollback Options
1. **In-app Layout Rollback (zero downtime)**: In Odoo → **App Management → Layout History**, click **Restore** on a prior layout version.
2. **Full Project & Database Rollback**:
   ```powershell
   .\ops\Restore-IconProject.ps1 -BackupDirectory 'D:\iCON_Backups\pre_dynamic_home_builder_20261208_004858'
   ```
   Then switch Git back to `feature/icon-odoo-admin-upgrade` if reverting source code.
