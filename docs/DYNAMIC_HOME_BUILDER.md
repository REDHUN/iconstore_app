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

Navigate to **iCON Store → App Management** (available to Store Managers and Business Administrators):
- **Home Page Builder / Home Page Layouts**: Open `iCON Store Home (Default)`.
- **Reorder & Configure Sections**: Drag-and-drop rows using the handle icon, toggle **Enabled** to show/hide sections, click **Duplicate** to clone a section, or open a section to edit only the fields relevant to its `section_type`.
- **Draft vs Live Isolation**: Edits save to the draft layout without affecting customers. A blue banner alerts you when draft changes are unpublished.
- **Mobile Preview**: Click **Mobile Preview** in the layout header to inspect an approximate mobile phone frame preview of your draft before publishing.
- **Validate & Publish**: Click **Validate** to verify rules/JSON/colors/dates, then **Publish Layout** to atomically create an immutable version (`v2`, `v3`, ...).
- **Layout History & Rollback**: Open **Layout History** (or the **Versions** tab on the layout) and click **Restore** on any previous version to roll back immediately without affecting orders, inventory, or catalog data.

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
