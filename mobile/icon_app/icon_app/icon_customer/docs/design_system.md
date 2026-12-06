# iCON design system

How the customer app looks, where each value comes from, and what you have to
touch to change it.

Written for Flutter developers working in `icon_customer`.

---

## 1. Where things live

| Piece | Where |
|---|---|
| Colour, type, spacing, radius, size tokens | `lib/core/design.dart` |
| `ThemeData` for light and dark | `lib/core/theme.dart` |
| Legacy token names (`IconColors`, `IconBrand`) | `lib/core/theme.dart` |
| Reusable components | `lib/shared/design/` |
| Motion tokens | `lib/core/motion.dart` (see `motion_and_illustration.md`) |
| Skeletons | `lib/widgets/shimmer.dart` |
| Empty and error states | `lib/shared/widgets/animated_empty_state.dart` |
| Font | `assets/fonts/Inter-*.ttf` (Inter 4.1, OFL) |

`core/theme.dart` re-exports `core/design.dart`, so a file that already imports
the theme has the tokens in scope.

---

## 2. The palette

One green, one lime, pure white, four greys. If you need a colour that is not
here, that is a design decision, not a code one.

| Token | Value | Used for |
|---|---|---|
| `IconPalette.primary` | `#0D3225` | headers, primary buttons, selected states, active icons |
| `IconPalette.accent` | `#C8F531` | the accent **on dark green**; never as text on white |
| `IconPalette.background` | `#FFFFFF` | every page, app bar, card, sheet and nav bar |
| `IconPalette.imageBackground` | `#F7F7F7` | the panel behind a product photo — the only non-white surface |
| `IconPalette.textPrimary` | `#111111` | titles, prices |
| `IconPalette.textSecondary` | `#6B7280` | captions, metadata, hints |
| `IconPalette.border` | `#EAEAEA` | card and field borders, the nav bar's divider |
| `IconPalette.success` / `.error` | `#16803C` / `#DC2626` | status only |

### Pure white is enforced, not hoped for

Material 3 blends `ColorScheme.surfaceTint` into any elevated surface. Leave it
at the default and every card, sheet and menu comes out faintly green — which
is hard to see on a phone and impossible to unsee in a screenshot. The light
theme therefore sets `surfaceTintColor: Colors.transparent` on each component
theme *and* `surfaceTint: Colors.transparent` on the scheme, and pins every
`surfaceContainer*` tier to white.

`test/design_system_test.dart` asserts all of that. If you add a component
theme that can be elevated, add it to that test.

### The legacy token sets

`IconColors` and `IconBrand` are the names the screens written before this
system used, in a few hundred places. **Every member now resolves to
`IconPalette`**, so there is one palette and changing a brand colour is still a
one-line edit. Do not add to them; new code uses `IconPalette`.

Two things to know about the mapping:

* `IconColors.ink` is **text**, not a surface. Dark panels use
  `IconPalette.primary` so they carry the brand green. If you see `ink` used as
  a background, that is a bug.
* `IconColors.surface` is the **image panel** tint, not a page ground. Page
  grounds come from `scaffoldBackgroundColor`.

### The one exception to pure white

`splashGround` in `splash_screen.dart` is `#FCFCFC`. The splash artwork is an
opaque GIF that carries its own near-white background, so the screen behind it
has to match exactly or the mark shows as a visible square. To make the splash
white like everything else, re-export `assets/gif/splash_screen.gif` on
`#FFFFFF` and point `splashGround` at `IconPalette.background`; a test in
`test/onboarding_assets_test.dart` samples the GIF and will confirm the match.

---

## 3. Type

One family — Inter, bundled — and six roles. Use `IconType`, not a bare
`TextStyle`.

| Role | Size / weight | For |
|---|---|---|
| `IconType.page` | 23 / 700 | screen titles |
| `IconType.section` | 18 / 600 | "Best deals today" |
| `IconType.product` | 14 / 600 | product names, two lines maximum |
| `IconType.price` | 18 / 700 | the selling price |
| `IconType.caption` | 12.5 / 400 | metadata, hints |
| `IconType.button` | 14 / 500 | button labels |

Nothing fixes a `textScaler`, so the platform's text-size setting applies
throughout. The fixed-height components (product card, category strip, product
rail) grow with it — see §5.

To change the family, change `IconType.fontFamily` and the `fonts:` block in
`pubspec.yaml`.

---

## 4. Spacing, radius, size

`IconSpace` is a 4 dp scale. The ones you will use most:

* `IconSpace.screen` (16) — horizontal padding of every screen
* `IconSpace.listPad` — the padding of a scrolling screen body: the screen
  gutter either side, a small lead-in under the header, and enough tail for the
  last card to clear a bottom bar
* `IconSpace.section` (24) — gap between two top-level sections
* `IconSpace.heading` (12) — gap between a heading and its content
* `IconSpace.grid` (12) — gap between product cards

Use `IconSpace.listPad` rather than writing a `fromLTRB` per screen. The form
screens each had their own `fromLTRB(20, 12, 20, 24)`, which put the account,
profile and checkout bodies on a 20 dp gutter while every list and grid sat on
16 — a 4 dp mismatch that is invisible on one screen and obvious the moment you
navigate between two. `PageHeader` is on `IconSpace.screen` for the same
reason: a title should share its content's left edge.

`IconRadius`: cards and fields are 14–16, pills are stadium-shaped.
`IconSize.control` is 48 — the height of a search field, a switcher and a
primary button, so the three line up.

---

## 5. Components

In `lib/shared/design/`. Each is presentational: the screen owns the state and
passes callbacks.

**`icon_primitives.dart`** — `IconCard`, `IconPressable`, `IconBadge`,
`IconActionButton`, `IconSectionHeader`, `IconImagePanel`, `IconNotice`.

`IconNotice` is the small bordered box that explains the state of the thing
next to it — "that combination is sold out", "pay on delivery is unavailable
here". It has four tones and deliberately no button: when the user has to *do*
something, that belongs in a real action, not in a tinted box. It exists
because the same box kept being hand-rolled per screen, each time with its own
radius, padding and grey.

**`icon_navigation.dart`** — `IconServiceSwitcher` (Store / Marketplace /
Repair), `IconAppHeader`, `IconSearchBar`, `IconBottomNavigation`.

**`icon_product.dart`** — `IconProductCard`, `IconAddToCartButton`,
`IconProductGrid`, `IconProductRail`.

**`icon_merchandising.dart`** — `IconBannerCarousel`, `IconTrustIndicator`,
`IconCategoryItem` + `IconCategoryStrip`, `IconBrandChip` + `IconBrandChipRow`.

**`icon_collapsing_header.dart`** — `IconCollapsingHeader`.

**`icon_states.dart`** — `IconSkeletonLoader`, `IconEmptyState`,
`IconErrorState`, `IconInlineError`.

### Fixed heights, and why they grow with text scale

A two-column grid is only level if every card is the same height, so
`IconProductCard.gridExtent` is a constant and the card's internals are a fixed
block with a `Spacer`. That is also exactly what overflows when the user scales
their text up, so `IconProductGrid` and `IconProductRail` add height in
proportion to the scale, and `IconCategoryItem.extent` is derived from the
tallest the item gets (tile + gap + two lines of label).

If you add a fixed-height component, add it to the `1.3x` and `1.6x` groups in
`test/design_system_test.dart`.

### The collapsing header

`SliverAppBar` collapses by clipping its toolbar, which leaves the service
switcher as a row of half tabs with their labels cut off.
`IconCollapsingHeader` fixes that by arithmetic rather than by taste. The
collapsible block is pinned to the top of the header and never translated, so
the shrinking sliver can only crop it from the bottom; the block is laid out
switcher-first, so the crop eats the bottom gap, then the app header row, then
the middle gap, and can only reach the tabs past 65% of the collapse. The fade
finishes at 35%. The switcher is therefore at zero opacity well before anything
could cut it — on any status-bar inset, including none.

The search bar is laid out from the bottom edge, which never moves, and the
status-bar inset is part of the header's own extent, so nothing lands under the
clock. If you change the block's order or heights, re-derive the 35%.

Mount it with `pinned: true, floating: true` — pinned keeps the search bar,
floating brings the switcher back on the first flick upwards rather than making
the user scroll to the top.

### Catalogue photos vs sellers' photos

`IconProductCard` uses `BoxFit.contain` by default: a catalogue photo is shot
against a white sweep and must never be cropped. Pass `coverImage: true` for a
seller's own photograph, which was not, and would otherwise sit in a card of
mostly empty panel. `ListingCard` in the marketplace does this.

---

## 6. The home screen's sections

`_kHomeLayout` in `lib/screens/iconstore/shop_screen.dart` is a list of
`_Section` values and is **the only place the running order is decided**. Each
case knows whether it has anything to show, so an empty collection leaves no
gap behind.

Where the data comes from:

| Section | Source |
|---|---|
| Banners, trust strip, categories, brands, best deals | `/shop/home` |
| New arrivals | `/shop/products?sort=newest` |
| Recently viewed | `AppPrefs.recentProducts()`, on the device |

Two sections named in the design brief are **not** built, because the backend
has no signal for them and inventing one would mean showing the customer a
claim that is not true:

* **Trending** needs a view or sales counter on `product.template`.
* **Personalised recommendations** needs a recommender, or at least
  co-view data.

Likewise, **making the order and visibility server-driven** needs a field on
the store content model that `/shop/home` does not return. When it does,
`_kHomeLayout` becomes its default rather than the whole truth.

### Categories are filtered against brands

The store team can name a category anything, and several are named after
brands — so the home screen was showing "Apple" as a category tile directly
above "Apple" as a brand chip. `_shoppingCategories` drops any category whose
name matches a brand's. It is a filter, not a deletion: the category still
exists in Odoo, is still reachable from search and from a banner, and comes
back the moment it stops colliding.

---

## 7. Loading, empty, error

Three rules:

* a screen that is **filling** shows a skeleton in the shape of its content
  (`IconSkeletonLoader`), never a spinner on a blank page;
* a screen that is **empty** says why and offers one way forward
  (`IconEmptyState`);
* a screen that **failed** distinguishes offline from server error
  (`IconErrorState`), because the user can only act on the first.

`IconErrorState.isOffline` reads the `network` code off `ApiException`. One
screen for both failures is what makes an app look like it is blaming the user
for its own outage.

The legacy `ErrorView` in `common/widgets/common.dart` is not a second system:
it forwards to the same illustrated state, so the older screens that call it
get the offline/server split without being rewritten. Prefer `IconErrorState`
in new code.

`RequestRecordListView` is where these three states are easiest to lose. It is
the shared body of Orders, Repairs and Sell requests, and it takes an
`EmptyStateKind` so each screen names its own illustration and copy. Its empty
case was once a bare centred string while `empty_orders.svg` sat unused in the
bundle — if a record screen ever looks like that again, that is the regression.
`test/request_records_test.dart` pins which state is shown for each input.

---

## 8. Dark mode

`buildDarkTheme()` is complete and `IconDesign.dark` has its tokens, but
`main.dart` still pins `themeMode: ThemeMode.light`, and that is correct for
now: dark mode is not finished.

What is done: the shared chrome (`PageHeader`, `BottomAction`, `TotalBar`,
`GroupCard`, `GroupLabel`, `PriceRow`, `StatusChip`), the record screens and
their detail pages, and the buying flow — cart, checkout, account, profile,
product details — resolve their surfaces from `IconDesign.of(context)`.
`TotalBar` in particular used to require six colours per call site, which is
why those bars stayed white however the theme was set.

What is left: roughly fifty files still name light surfaces directly, mostly
the marketplace (`listing_details`, `chat_*`, `browse_tab`), the repair and
sell flows, and the product-detail sub-widgets. Many of their `AppColors.white`
uses are legitimate — white content sitting on the dark green brand surface —
so they need reading, not a find-and-replace. Flip `themeMode` only once those
are converted; a half-converted dark mode is worse than a light-only app.

```bash
# the files that still need reading
grep -rln "AppColors.background\|AppColors.white\|AppColors.card" lib/screens
```

---

## 9. Checks

```bash
flutter analyze
flutter test
```

`test/design_system_test.dart` covers the theme's whiteness, the brand colours,
the font, every screen at four window sizes and two text scales, and the
individual components' contracts. Run it after any change to
`design.dart` or `theme.dart`.

`test/shop_flow_layout_test.dart` renders the buying flow — cart, checkout,
account, profile, orders and the three record detail pages — at 320 / 390 /
430 / 834 dp and at 1.6x text. `test/request_records_test.dart` pins the
record list's three states.

Render at 320 dp **and** at 1.6x text, not just at one comfortable size. Both
overflow bugs found during the last design pass were invisible at 390 dp and
1.0x: a hug-width `BrandButton` let its label run past the screen edge, which
broke the action on every empty state, and a record tile's amount competed
with its title for a column only 170 dp wide.
