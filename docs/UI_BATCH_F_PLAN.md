# Batch F — implementation plan

Three product decisions deferred from the iCON Store UI/UX work (batches A–E,
completed 2026-12-13). None of these is a refactor: each one changes what the
app does, so each needs a decision before code.

Batches A–E deliberately did not touch dark mode, navigation structure, or
wishlist persistence.

---

## F1. Dark mode: finish it or remove it

### Where it stands

| Piece | State |
|---|---|
| `buildDarkTheme()` | written, complete |
| `IconDesign.dark` | written, complete, registered as a theme extension |
| `IconDesign.of(context)` at call sites | ~300 reads, all paid for on every build |
| `main.dart` | `themeMode: ThemeMode.light` — the dark theme is never selected |

So the app carries a dark theme it cannot show. Every widget pays to look up
tokens that can only ever return one value, and dark-only branches — the
condition tile's `featuredChipOnAccent`, for instance — are unreachable.

### Why it cannot simply be switched on

`IconType` bakes a light-mode colour into each const style:

```dart
static const section = TextStyle(
  fontSize: 20.5,
  color: IconPalette.textPrimary,   // near-black, always
);
```

**149 of 165** `IconType` uses never override that colour, including
`IconSectionHeader`, which every section title on the home page flows through.
Flipping `themeMode` today gives near-black headings on a `#0A1711` ground.

The same applies to the condition chips (`AppTokens.chipNewBackground` and
friends are light-mode pairs) and to the two condition-tile accents.

### Option A — ship dark mode

1. **Strip colour from `IconType`.** Remove `color:` from all eleven styles.
   The analyzer will not catch the fallout, so this must be paired with step 2
   in one change.
2. **Resolve colour at the call site**, from `IconDesign.of(context)`. Mostly
   mechanical: `style: IconType.section` becomes
   `style: IconType.section.copyWith(color: d.textPrimary)`. Consider instead
   adding `IconType.sectionOf(context)` helpers so call sites stay short and
   the resolution lives in one file.
3. **Give the condition chips a dark pair.** `ProductCondition.chipBackground`
   and `chipForeground` become context-aware, or `WidgetStateColor`-style
   resolved values. Three conditions × two modes = six pairs, all needing a
   4.5:1 check on their own ground.
4. **Audit the direct `AppColors.*` uses on surfaces.** 805 references; most
   are fine (they are brand colours that do not change), but every one used as
   a *surface* or as *text on a surface* needs to come from `IconDesign`
   instead. Grep for `AppColors.white`, `AppColors.black*`, `scrim*`,
   `shimmer*` first — those are the likely breakages.
5. **Add `ThemeMode` to preferences** and a control in Account. `app_prefs.dart`
   already stores the nav-style choice; follow that pattern.
6. **Test both modes.** `test/design_system_test.dart` already renders the
   store home at four widths; parameterise those cases over `ThemeMode` rather
   than writing a parallel suite.

Estimate: 2–3 days, most of it step 4. Risk is spread thin across the whole
app rather than concentrated, which makes it hard to review in one pass.

### Option B — remove dark mode

1. Delete `buildDarkTheme()`, `IconDesign.dark`, and the `dark*` members of
   `AppColors`.
2. Collapse `IconDesign.of(context)` to a const — or leave the indirection in
   place, which costs little and keeps the door open.
3. Delete the unreachable dark branches (the condition tile's
   `featuredChipOnAccent` is the only one found so far).

Estimate: half a day. Removes about 60 lines and some dead branching.

### Recommendation

**Option A, but only if dark mode is actually on the roadmap.** The honest
read is that the half-built state is the worst of the three: it costs the
indirection and the reader's attention without ever showing a dark screen.
If there is no near-term plan to ship it, Option B is the better engineering
decision and Option A can be revisited from a clean base — the token
architecture after batch B makes it straightforward to reintroduce.

What is *not* acceptable is leaving it as it is, because the next person to
read `IconDesign.dark` will reasonably assume it works.

---

## F2. Duplicate navigation

### What is duplicated

In the `oneBar` shell — the default layout — two controls change service:

- the segmented `Store | Market | Repair` switcher, inside the Store's
  collapsing header
- the first three slots of the bottom bar

Both call `MainShellViewModel.setSection` and both read the same active index,
so they cannot disagree. The file says so itself: *"Both ways of switching
service are live at once and share one piece of state."*

Account is also reachable twice: the bottom bar's fifth slot, and the person
button in the Store header.

This is not a bug. It is two controls teaching two different mental models of
how the app is organised, which is what the design system's §8 is about.

### Options

**Option A — the bar owns service switching.** Drop the switcher from the
`oneBar` layout; keep it in `classic`, which has no service slots on its bar.

- `ShopScreen` already takes `onSelectSection` as nullable and renders no
  switcher when it is null, so this is a one-line change at the call site in
  `_OneBar`.
- The Store header gets ~52dp shorter, which is 52dp more catalogue above the
  fold.
- `test/ui_smoke_test.dart` has a case named *"one bar keeps the service
  switcher on the three services"* that asserts the current behaviour; it
  would be inverted.
- Account stays in both places. That one is defensible: the bar is for
  navigation, the header button is a shortcut from inside a task.

**Option B — the switcher owns service, the bar owns everything else.** Bottom
bar becomes `Shop | Sell | Account`, services move entirely to the switcher.

- Larger change; the switcher is only present on Store, so Market and Repair
  would need the fixed `ServiceBar` on every screen (they already have it).
- Makes the bar shorter and each slot wider.
- More disruptive to muscle memory for existing users.

**Option C — leave it.** Redundant navigation is a real pattern in large
retail apps, and the two controls genuinely cannot desync.

### Recommendation

**Option A.** It is a small, reversible change, it reclaims vertical space on
the busiest screen, and it leaves one obvious answer to "how do I get to
Market?". Worth watching the Market/Repair entry rate for a week after, since
the switcher is currently the more visible of the two routes.

---

## F3. Wishlist persistence

### What is broken

`ShopViewModel` holds the wishlist in memory and nowhere else. There is no
repository method, no service call, no `NyStorage`/`SharedPreferences` key.
`ProductListViewModel` keeps a **second, separate** set.

Consequences a shopper sees:

1. Hearts reset on every app launch.
2. The home page and a product list disagree about the same phone.
3. The wishlist does not follow the account to another device.

Batch D's `WishlistController` fixed the *rendering* cost of a heart tap
(measured: 1,782 widgets rebuilt → one card) and made the home page's flags
single-sourced, but it deliberately changed nothing about storage. It is the
right seam to build on: it already reports every change through `onChanged`,
and it has `replaceAll(Set<int>)` for loading a wishlist from elsewhere.

### Server work needed first

No endpoint exists. Minimum viable contract:

```
GET    /api/v1/wishlist              -> { ok, data: { product_ids: [int] } }
POST   /api/v1/wishlist/{product_id} -> { ok }
DELETE /api/v1/wishlist/{product_id} -> { ok }
```

Model side, in a new `icon_mobile_api` controller plus a
`res.partner`↔`product.template` many-to-many — or an explicit
`icon.wishlist.line` model if the business wants dates on it (for "saved 3
weeks ago, now ₹4,000 cheaper" messaging, which is the usual reason to want a
wishlist at all).

Note this is the one item here that touches the Odoo side. Batches A–E did not.

### Client work

1. `WishlistRepository`, following `ShopRepository`'s shape, with the same
   cache-first behaviour: read the cached ids, render immediately, reconcile
   with the server in the background.
2. Promote `WishlistController` from a per-view-model object to an app-level
   `ChangeNotifierProvider` beside `CartState` and `AuthState`, so the Store,
   product lists, product details and Saved Ads all read one set.
3. Point `ProductListViewModel` at it and delete its private set.
4. Optimistic writes: set the flag, call the server, revert the flag and show
   a message if the call fails. `CartState` does not currently do this, so
   pick one pattern and apply it to both.
5. Clear on sign-out — `AuthState` already broadcasts that.
6. Guest behaviour: decide whether an unauthenticated shopper can wishlist at
   all. Simplest is to keep a local-only list and merge it into the account's
   list on first sign-in; the alternative is prompting for sign-in on the
   first tap, which costs conversions on a browse-first storefront.

### Recommendation

Worth doing, and worth doing *after* F1 and F2 — those are a day's work
between them, this one has a server dependency and a guest-account decision
behind it. The client seam is already in place, so nothing is blocked by
waiting.

**Open question for the business before any code:** should a wishlist
notify on price drops? That answer decides whether the server model needs
per-line timestamps and a captured price, and it is much cheaper to decide now
than to migrate later.

---

## Not in Batch F, and why

Two items from the original audit were closed rather than deferred:

- **Cross-section product de-duplication.** Dropped on instruction: valid
  products are not to be hidden from a section solely to avoid repetition.
  Curating which phones appear in which section remains a back-office job, and
  the Home Builder already supports it.
- **`HomeSectionRenderer.supportedTypes` as dead code.** The original audit
  called this unused. It is not — `test/condition_grid_test.dart` asserts
  against it. The claim was wrong and is withdrawn.

One item is still open and unowned:

- **`_SafeSectionBoundary`** in `shop_screen.dart` promises that "a malformed
  section cannot take down the rest of the home page" and its body is
  `return child;`. It provides no isolation. Either implement it with a scoped
  `ErrorWidget.builder`, or delete it — but it should not keep reading as a
  guarantee during review while being a no-op. This is small enough that it
  does not need its own batch; it needs someone to decide which way.
