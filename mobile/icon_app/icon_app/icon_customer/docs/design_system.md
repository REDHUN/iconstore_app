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
| The colours of the Marketplace map | `assets/map/map_style.json` |
| Moving light and icons | `assets/lottie/`, drawn by `SoftGlow` and `MotionGlyphButton` |
| Splash logo | `assets/lottie/splash_logo.json`, drawn by `SplashMark` |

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
`LegacyColors` are aliases that point into `lib/theme/`. They are **deprecated**:
do not add a use. No screen reads the colours among them any more, because they
are constants and cannot follow a theme from the shop. For the older widgets
there are `IconDesign.of(context)` and `context.iconType`, which do.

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

### The shop's own colours

The shop can choose four colours in Odoo (App Theme): main, accent, page and
text. `AppThemeColors.of` makes the other roles from them, in the steps our navy
takes, and moves a shade until words on it can be read. `StoreTheme` asks the
shop, keeps the answer for the next start, and `AppThemeScope` draws the app in
it. With no theme the app is `midnightNavyTangerineLight`, exactly.

So a role from `context.colors` follows the shop, and a constant does not. The
old names of section 1 and `AppPalette` in a screen are constants.
`success`, `danger` and `warning` never follow: they say something.

A theme can bring a pale main colour or a dark accent, so choose by what you
draw, not only by the colour. In our own colours each of these is the plain role:

| `context.colors` | For |
|---|---|
| `mainBlock`, `blockWell` | a card filled with the main colour that has quiet words, and a disc on it |
| `mainInk` | the main colour as a line, an icon or a link on the page |
| `onActionPrimary`, `onAccent`, `wordsOn(ground)` | words on a fill |
| `markOn(ground)`, `mainOn(ground)`, `inkOn(ground)` | a tick, an icon or a word on a coloured ground |

The page behind the cards is `pageGround`; a card or a sheet that lies on it is
`surface`, which stays white. The Marketplace's own colours are in
`context.market`, and the sky of the product page in `AppProduct.sky(colors)`.

### On navy

Wrap whatever stands on a navy block in `InverseColors(ground: …)`. Inside it
`textPrimary` is white, `accent` is the bright orange and `actionPrimary` is a
white pill, so a component does not need a version for navy.

Never put a white box straight on navy. A photo with a transparent background
(`image_is_cutout`, or `cutout` in `gallery`) floats; any other stands on a white
card with radius 26.

### The header from Odoo, and the light style

The top of the app can be chosen in Odoo (`docs/DYNAMIC_HOME_BUILDER.md`, App
Header). `HeaderLook` holds what came: two colours, a style, and perhaps a
picture, an animation, and colours for the words and icons. Null is the app's
own navy.

Wrap whatever stands in the header in `HeaderColors(look: …, ground: …)`. With no
look, and with a dark one, it is `InverseColors`. With a light one the words are
dark blue. Inside it, ask for the part: `context.masthead.tab`, `.mark`,
`.fieldText`. Never ask whether the header is light.

The two colours behind the header are the shop's. These are the app's own, in
`MastheadColors.light`:

| Part | Light style |
|---|---|
| Open tab and panel | white: 100%, 92% at 20%, 66% at 45%, 30% at 78%, 0% at the foot |
| Its edge | white: 100%, 95% at 20%, 30% at 50%, gone at 85% |
| Tab names | `#0E1730` |
| Tab icons | `#17294D`, and `#E8540F` on the open tab |
| Logo, bell, bag, search icons (`mark`); hero button; open dash (`dash`) | `#17294D` |
| Brand New / iCON Renewed | `#0E1730` chosen, `#3A4663` not chosen |
| Line under them, and under the header when scrolled | `#17294D` at 14% |
| Search field | white, border `#C3D4F2`, words `#56617A`, divider `#C6D1E5` |
| Hero title and text | `#0E1730`, `#465069` |

The shop may choose four of them, in either style (`MastheadColors.wearing`):

| From Odoo | Takes the place of |
|---|---|
| `text_color` | tab names, Brand New / iCON Renewed |
| `selected_text_color` | the open tab's name and the chosen page's; without it they are `text_color` |
| `icon_color` | logo and STORE, bell, bag, search icons, icons of the tabs that are not open |
| `highlight_color` | icon of the open tab, line under the chosen page |

What is not chosen is drawn in the same colour at 80%; in the light style the
tab names and icons stay full. The hint in the search field, the hero and its
dashes keep the app's colours, and so does an open tab cut from the white page
under a dark header.

From back to front: the two colours, the picture, the tab and panel, the
animation, the words. The picture and the animation were drawn 412 wide with the
tabs 44 from the top; `header_art.dart` puts that point at the real tabs. The
animation is left out above text size 1.3, over 300 KB and when it cannot be
read, and rests on its first frame with reduced motion.

The exchange pages stay navy. The product page has a light stage of its own,
whatever header is on: `AppProduct.sky` with `AppProduct.light` behind the
phone, and `LightBlockColors` for the dark words and icons on it.

The Marketplace draws the tabs and the header's sky itself, because they scroll
away with its list (`MarketSky`, `MarketTabRow`). Under a light header the sky
goes over into the page 310 below the tabs; under a dark one, and with none, it
ends at the tabs and the page is white. Repair keeps the fixed `ServiceBar`.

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
* No shadows, except under the hero card, under a cut-out phone, and on the
  Marketplace, whose white cards, buttons and pins stand on a sky or a map.
* Measurements that belong to one page have a file of their own: `app_home.dart`,
  `app_product.dart`, `app_exchange.dart`, `app_masthead.dart`,
  `app_splash.dart`, `app_welcome.dart`, `app_market.dart`.

---

## 5. Components

In `lib/ui/components/`. A component is given what to show and tells the screen
what was tapped. It holds no data and calls no server.

| For | Use |
|---|---|
| A navy block with the white sheet over its foot | `NavyHeader` |
| The light product stage with the sheet over its foot, which scrolls away | `SheetScaffold` |
| The colours of a phone | `ColourSwatchPicker`: a sliding row of photos, or round swatches with names |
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
| A phone somebody sells | `ListingCard`, in `listingGrid`; high in a row: `ListingCard.extentFor` |
| The photo in it | `ListingPicture`: a photo fills the area, a picture with a clear ground is shown whole |
| Its condition and its heart | `ConditionDot`, always beside the word; `SaveHeart` |
| A card with buttons on it, for a screen reader | `ReadInOrder` |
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

## 7. The Marketplace

Everything it needs is in `AppMarket` and in `lib/screens/market/widgets/`.

**The list.** The tabs, the title and the filters are the first rows and scroll
away. A white bar with the search and the filters comes after 250 and goes at
200. There are two rows of buttons but only one search field: it moves between
them, so typing goes on. The number on the filter button counts brand, condition,
storage, price, inspected, and bill and box together; the order is not a filter.
The number of phones is of those loaded so far, with a plus while there are more.
The sell card stands after the fourth phone.

**The card.** Every card in a row has one height, for any ad: work it out with
`extentFor`, never write a number. Papers and storage are shown only when the ad
has them, and the storage only when the name does not say it already. With large
text the name has more lines and the town a line of its own.

**The map.** Google's, in our colours. Three rules:

* Google's name may never be covered. What lies on the map at its foot goes into
  the map's `padding`.
* No pin lies on another. `groupPins` puts phones that are too close on one pin;
  it works on the size the pins have on the screen and is done again when the map
  stands still at another zoom.
* The cards and the pins are the same phones, and one of them is chosen in both.
  "Search this area" comes only when a finger has moved the map, never when the
  app did.

A pin is a picture and not a widget (`MapPinIcons`), drawn once and kept. In a
test the map is `FakeMap` (`test/support/fake_map.dart`).

---

## 8. Loading, empty, error

* A screen that is **filling** shows a skeleton in the shape of its content.
* A screen that is **empty** says why and offers one way on.
* A screen that **failed** says whether the phone is offline or the server is at
  fault, and can be tried again: `ErrorView(error, onRetry: …)`.
* An optional part of a page, such as "More phones to look at", is left out
  instead.

The drawings in `assets/illustrations/` still have the green and lime of the old
look. See `motion_and_illustration.md` before running their generator.

---

## 9. Motion

One loop is allowed: the soft light behind a phone. No rings, coins or floating
shapes. Take a duration through `AppMotion.of(context, …)` and ask
`AppMotion.loopsEnabled(context)` before looping, so that a phone set to reduced
motion gets none.

---

## 10. Dark mode

Not finished. `themeMode` is pinned to light in `main.dart`, because the screens
still on the old names cannot follow a palette.

---

## 11. Checks

```bash
dart format --output=none --set-exit-if-changed lib/theme lib/ui
flutter analyze --no-fatal-infos
tool/check_theme_tokens.sh
flutter test --exclude-tags golden
```

Look at a changed screen at 360 and 412 wide, at text size 1.0 and 1.6, with
reduced motion on, with no internet, and with a long name. Most layout faults
found so far could not be seen at one comfortable size.
