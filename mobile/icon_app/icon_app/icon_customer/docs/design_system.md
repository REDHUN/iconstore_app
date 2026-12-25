# iCON design system

How the customer app looks, where each value comes from, and what to touch to
change it. For Flutter developers working in `icon_customer`.

The approved design is in `docs/new_ui/` at the root of the repository:
`DESIGN-SPEC.md` and the pictures in `reference/`. **Where this guide and the
spec disagree, the spec wins.** The app was dark green and lime before; if you
find those colours described anywhere as current, that text is out of date.

---

## 1. Where things live

| Piece | Where |
|---|---|
| Every raw value: colour, type, space, radius, size, shadow, motion | `lib/theme/` |
| The one import a widget needs | `lib/theme/theme.dart` |
| Reusable components | `lib/ui/components/` (`components.dart` exports them) |
| Older shared widgets, still in use | `lib/common/widgets/` |
| Skeletons | `lib/common/widgets/shimmer.dart` |
| Empty and error states | `lib/common/widgets/animations/animated_empty_state.dart` |
| Fonts | `assets/fonts/` (Inter and Instrument Sans, both OFL) |
| Line icons | `assets/icons/`, named by `AppGlyph` |
| Moving light and icons | `assets/lottie/`, drawn by `SoftGlow` and `MotionGlyphButton` |

A widget asks for a role, never for a value:

```dart
Text('Popular right now', style: context.text.sectionSmall);
ColoredBox(color: context.colors.surfaceMuted);
```

`tool/check_theme_tokens.sh` fails the build when a raw colour, font size,
shadow or duration appears outside `lib/theme/`, or when a count in its baseline
goes up.

### The old names

`IconPalette`, `IconColors`, `IconBrand`, `IconType`, `IconSpace` and
`LegacyColors` are aliases that point into `lib/theme/`. About eighty files still
use them. They are **deprecated**: do not add a use. They are constants, so a
widget reading them cannot follow a change of palette or be drawn on navy.

---

## 2. Colour

The palette is `AppPalette.midnightNavyTangerineLight`: navy, one orange, white.

| Role (`context.colors`) | Value | Used for |
|---|---|---|
| `actionPrimary` | `#1A3263` | main button, chosen chip |
| `surfaceInverse`, `headerGround` | `#16284C` | navy blocks, top of the gradient |
| `inverseGroundEnd` | `#0B1430` | navy blocks, foot of the gradient |
| `textPrimary` | `#111C36` | text |
| `textSecondary` | `#4A5670` | quiet text, also on a tint |
| `textTertiary` | `#5F6B87` | quieter text, on white |
| `textOnInverse`, `textOnInverseMuted` | `#FFFFFF`, `#C3CCDF` | text on navy |
| `accent` | `#C2410C` | orange **text** |
| `accentSoft` | `#F4631E` | orange **graphics**: a ring, a tab line, progress. Never text on white |
| `surface`, `pageGround` | `#FFFFFF` | page, card, sheet |
| `surfaceMuted` | `#F5F7FC` | tile and field fill |
| `borderHairline`, `border` | `#E4E9F3`, `#D5DCEB` | rules, card edges |
| `success`, `successWash` | `#0B7A55`, `#E8F3EE` | a saving, "We'll tell you". Status only |
| `danger` | `#B42318` | errors only |

Green is not a brand colour here. It means money saved or a thing done.

The tint of a phone card (`card_tint`) and its light (`glow`) come from the
server. Read a tint with `AppPalette.fromHex(value, fallback)`; without one, use
`surfaceMuted` and no light.

### On navy

Wrap whatever stands on a navy block in `InverseColors(ground: …)`. Inside it
`textPrimary` is white, `accent` is the bright orange and `actionPrimary` is a
white pill, so a component does not need a version for navy.

Never put a white box straight on navy. A photo with a transparent background
(`image_is_cutout`, or `cutout` in `gallery`) floats; any other stands on a white
card with radius 26.

---

## 3. Type

Two families. **Instrument Sans 600** for headings, **Inter** for everything
else. Every price is Inter: Instrument Sans has no ₹ sign.

| Role (`context.text`) | Size / line | For |
|---|---|---|
| `display` | 32 / 38 | product name on its page |
| `title` | 28 / 32 | hero title, screen title |
| `flowTitle` | 26 / 32 | the title over the four exchange steps |
| `section` | 22 / 28 | home section |
| `sectionSmall` | 20 / 26 | section inside a page |
| `cardTitle` | 17 / 22 | category tile |
| `productName` | 15 / 20 | name on a card |
| `body`, `bodySmall` | 15 / 22, 14 / 20 | running text |
| `label`, `caption` | 14 / 20, 12 / 16 | list title, small text |
| `priceLarge`, `price`, `priceSmall` | 30, 19, 16 | prices |

`lib/theme/app_typography.dart` is the only place a size is written. Sentence
case everywhere, no all-caps labels in anything new.

The phone's text size applies everywhere. A box that holds words grows with
them: use a minimum height, or multiply by `AppMasthead.scaleOf(context)`. When a
row of labels must stay on one line, `fitLabels` and `fitWords` find the largest
size that fits. A price is never cut short.

---

## 4. Space, shape, size

* `AppSpacing.page` (20) is the gutter of every screen. Do not write 16 or 20
  beside it.
* `AppSpacing` is a 4 dp scale; 12 between cards; `AppHome` has the 36 between
  home sections.
* `AppRadius`: chip and button in a bar are pills, tile and panel 20, hero card
  26, the white sheet over navy 28.
* `AppSize.minTap` (48) is the smallest tap area, whatever the drawing measures.
* No shadows, except under the hero card and under a cut-out phone.
* Measurements that belong to one page have a file of their own: `app_home.dart`,
  `app_product.dart`, `app_exchange.dart`, `app_masthead.dart`.

---

## 5. Components

In `lib/ui/components/`. A component is given what to show and tells the screen
what was tapped. It holds no data and calls no server.

| For | Use |
|---|---|
| A navy block with the white sheet over its foot | `NavyHeader`; `NavySheetScaffold` when it scrolls away with the page |
| The header of an exchange or sell step | `PageHeader(navy: true)` with `StepProgress` |
| Store / Marketplace / Repair | `FolderTabs` |
| Brand New / iCON Renewed | `UnderlineTabs` |
| A soft light behind a phone | `SoftGlow` |
| A phone card | `ProductCard` |
| A phone card in the flash sale | `ProductCard(sale: ProductCardSale.of(…))` |
| A phone's photo on its brand's colour | `TintedPhoto` |
| A picture on a tile | `TilePicture` |
| The bar at the foot of the product page | `StickyActionBar` |
| Search on a sheet, on navy | `SearchField(filled: true)`, `MastheadSearch` |
| A choice of chips | `AppFilterChip` |
| A tap that answers the finger | `AppPressable`, `AppPressableCard` |

---

## 6. The home page

The order of the home page comes from Odoo (`docs/DYNAMIC_HOME_BUILDER.md`). The
app draws the sections it knows, in the order they were sent, and skips the
rest. **Every new server field may be missing**, and the page must still look
right: older servers are in use.

Never invent a price, a discount, a stock level, a count or a warranty. If the
server does not send it, do not draw it.

---

## 7. Loading, empty, error

* A screen that is **filling** shows a skeleton in the shape of its content.
* A screen that is **empty** says why and offers one way on.
* A screen that **failed** says whether the phone is offline or the server is at
  fault, and can be tried again: `ErrorView(error, onRetry: …)`.
* An optional part of a page, such as "More phones to look at", is left out
  instead.

The drawings in `assets/illustrations/` still have the green and lime of the old
look. See `motion_and_illustration.md` before running their generator.

---

## 8. Motion

One loop is allowed: the soft light behind a phone. No rings, coins or floating
shapes. Take a duration through `AppMotion.of(context, …)` and ask
`AppMotion.loopsEnabled(context)` before looping, so that a phone set to reduced
motion gets none.

---

## 9. Dark mode

Not finished. `themeMode` is pinned to light in `main.dart`, because the screens
still on the old names cannot follow a palette.

---

## 10. Checks

```bash
dart format --output=none --set-exit-if-changed lib/theme lib/ui
flutter analyze --no-fatal-infos
tool/check_theme_tokens.sh
flutter test --exclude-tags golden
```

Look at a changed screen at 360 and 412 wide, at text size 1.0 and 1.6, with
reduced motion on, with no internet, and with a long name. Most layout faults
found so far could not be seen at one comfortable size.
