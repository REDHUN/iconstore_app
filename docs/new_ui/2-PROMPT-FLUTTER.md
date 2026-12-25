# Prompt: Flutter side

Open your coding tool in `D:\development\oodo\icon_mobile_phone_marketplace` and paste everything below the line.

---

You are bringing a new, approved design into the iCON Store customer app: `mobile/icon_app/icon_app/icon_customer`. Change how it looks. Keep how it works.

Read these first:
- `docs/new_ui/DESIGN-SPEC.md`: exact sizes and rules
- `docs/new_ui/reference/`: open every picture and compare as you build
- `lib/theme/`, `lib/ui/components/`, `lib/screens/shop/`, `lib/screens/product_details/`, `lib/common/widgets/device_picker.dart`

**Old guides to ignore.** `.claude/skills/icon-premium-ui/SKILL.md`, `docs/design_system.md` and `MOBILE-DESIGN.md` describe an older green and lime look. The app now uses `AppPalette.midnightNavyTangerineLight`. For colour, type, spacing and motion, `DESIGN-SPEC.md` wins. Their rules on architecture, accessibility and tests still apply. Step 5 updates them.

## Safety rules

1. If `git status` shows uncommitted changes, stop and ask me to commit them. Then work on a new branch, `feature/new-ui-app`.
2. Keep Provider, GetIt, the repositories and the view models. No new state management.
3. Do not change cart, checkout, payment, login, exchange pricing or navigation logic.
4. No raw colours, sizes, shadows or durations outside `lib/theme/`. `tool/check_theme_tokens.sh` must pass, and no number in its baseline may go up.
5. The only new package is `lottie`.
6. Every new server field may be missing. The app must still look right with today's backend.
7. No invented prices, stock, counts or claims.
8. Only restyle the screens in the spec. Marketplace, Repair, Cart and Account keep their layouts.

Work in five steps. After each one, run the checks, show me screenshots beside the reference picture, and **wait for my yes**.

## Step 1: foundations

- Copy `docs/new_ui/assets-flutter/lottie/` to `assets/lottie/`, `icons/` to `assets/icons/`, and the fonts to `assets/fonts/`. Add them to `pubspec.yaml`.
- Heading font: in `app_typography.dart`, change `displayFamily` from `Inter Tight` (it was never bundled) to `Instrument Sans`, and heading weights from 700 to 600. Set sizes from the spec. **Prices stay in Inter**, because Instrument Sans has no ₹ sign. Check every style that uses `displayFamily` for prices, such as `displayHero` on the exchange quote, and move those to Inter.
- Colours: follow the table in the spec. Add only one new role, `inverseGroundEnd`, to every palette. Make `pageGround` white and `AppSpacing.page` 20 in this palette. Then look for screens that hard-code 16 beside it.
- New components in `lib/ui/components/`:
  - **`SoftGlow`**: plays one Lottie file behind its child, picked by the `glow` value. Not interactive, hidden from screen readers, in a `RepaintBoundary`. It stops when `AppMotion.loopsEnabled` is false, when off screen, and when the app is in the background. An unknown or missing value draws nothing.
  - **`NavySheetScaffold`**: navy gradient header with the white rounded sheet over it. Product and exchange both use it.
  - **`FolderTabs`**: the three service tabs, drawn with a `CustomPainter` from the real width.
  - **`UnderlineTabs`**: the Brand New / iCON Renewed tabs.
- If `icon_bell`, `icon_bag` or `icon_mic` fails to load, the normal icon must still show. They play once on tap, over the normal icon.

## Step 2: home header and hero

Files: `shop_screen.dart`, `icon_collapsing_header.dart`, `icon_navigation.dart`, `service_bar.dart`, `banner_carousel_section.dart`

- Bring back the service tabs. They are off through `kShowServiceSwitcher = false`. Use `FolderTabs` with the labels Store, Marketplace and Repair, also in `ServiceBar`, so people can come back from the other two. They share `MainShellViewModel.setSection` with the bottom bar, so the two can never disagree.
- Order: folder tabs, logo row, condition tabs, search. Bell and bag are plain icons with a 48 tap area. Hide the account button here, because Account is in the bottom bar. Keep the cart count.
- Keep the current scroll behaviour: tabs and logo slide away, condition tabs and search stay pinned on solid navy. Keep the text-size support.
- When the first section is a `banner_carousel` with `display_style: hero_card`, draw it inside the masthead with the colour taken from its picture. Blur a small copy of the image and cache the result, so scrolling stays smooth. Check it on a low-end Android phone.
- Banner fields already sent: `headline`, `subtitle`, `cta_label`, `image`, `bg_color`, `action`. New: `image_fit`.
- Keep the 5 second timer, touch to hold, and reduced motion from `BannerCarousel`. No pause button.
- Without `hero_card`, keep today's banner under a solid navy header.

## Step 3: home sections

Update the widgets that `HomeSectionRenderer` already uses. Read `display_style` from `section.config.raw`. Without it, keep today's look.

| Section | File | Change |
|---|---|---|
| Shop by Brand (`rail`) | `brand_grid.dart` | Hide the names but keep them for screen readers. Ring only while pressed |
| Just Landed | `product_carousel_section.dart`, `product_card.dart` | Tinted photo panel with `SoftGlow`, heart top right |
| Shop by Category | `mixed_category_grid.dart` | Taller tiles, text top left, phone below, `SoftGlow` |
| Kind of phone (`feature`) | `mixed_category_grid.dart` | One tall and two short full-picture tiles |
| Shop by Budget (`steps`) | `budget_grid.dart` | Four rising steps |
| Trust strip | `trust_benefits_section.dart` | Columns with two-line labels |
| 50+ checks | new `quality_checks_section.dart` | Points and tabs share one selection |
| More from iCON | new `service_links_section.dart` | Sell card and small tiles |

- Add `quality_checks` and `service_links` to `supportedTypes`, the renderer and the skeleton. Keep skipping unknown types.
- `ProductCard` is used on many screens. Add the tint as an option, and check search, product list and flash sale afterwards. Keep its text-size maths correct.
- Product cards use `card_tint` and `glow`. Category tiles use `bg_color` and `glow`.
- Use the server's order. Do not fix an order in the app.

## Step 4: product page

Files: `product_details_screen.dart` and its `widgets/`, `sticky_action_bar.dart`

- Build the navy stage. Use the new `gallery` list (`url`, `cutout`), and fall back to `images`. A cutout floats on navy. Any other photo goes in a white card. Never show a white box on navy.
- Keep swiping between photos, the photo counter and the Hero animation from the card. Test the Hero with both photo kinds.
- Keep the honest colour rule (`galleryMatchesColour`). When it is false, name the colour that is shown if the data says it. Otherwise write "Shown in another colour".
- Restyle `ProductOptionsCard`. It must still handle **any** attribute, including the Renewed grade and its grade guide, not just storage and colour.
- Do not change `pickOption`. Tapping an unavailable option already moves to a combination that is in stock when there is one.
- **Sold out:** the button becomes "Notify me", using `POST /shop/stock-alerts`. If the person is not signed in, use the same sign-in flow as checkout, then continue. After success show "We'll tell you", and tap again to cancel. If the endpoint is missing, show "Sold out" as today.
- When the person taps the "Back in stock" message, open that product. Check `push_notification_service.dart` and the notifications screen.
- Keep "Go to bag (n)". Use the word "bag" instead of "cart" on this page and in the header.
- The heart on this page forgets when you leave, and the wishlist on the home page is not saved either. Do not hide this. Tell me, and suggest a small fix as separate work.
- "More phones to look at": use `ShopRepository.fetchProducts` with the same condition, without the current phone. Hide the row if it is empty or fails.

## Step 5: exchange, tests and guides

Files: `device_picker.dart`, `PageHeader` in `common.dart`, `step_progress.dart`

- Restyle step 1 (brand) and step 2 (model). `SellStartScreen` uses the same screens for selling, so check both titles.
- Popular cards show the photo and "Get up to {price}". `max_buyback_price` is already sent. Leave the line out when it is 0.
- Brands go in 4 columns, or 3 when the text size is large. Keep search, series chips, loading, empty and error states, and the back behaviour.
- Give `PageHeader` and `StepProgress` a navy version. Use it for variant, questions, quote and booking too, so the whole flow matches. Leave the content of those screens alone.
- Update the old guides listed at the top to the current colours, type and rules, so later work does not bring the green back.

## Checks after every step

```
dart format --output=none --set-exit-if-changed lib/theme lib/ui
flutter analyze --no-fatal-infos
tool/check_theme_tokens.sh
flutter test --exclude-tags golden
```

If a check already failed before your change, say so. Do not hide it.

Add widget tests for: `SoftGlow` with reduced motion and with a missing file, both new sections, a home layout without any new field, the sold-out button in each state, and a photo with and without a transparent background.

Look at every changed screen on: 360 and 412 wide, text size 1.0 and 1.6, reduced motion on, slow or no internet, and long names.

At the end report: files changed, what each step looks like, check results, anything that differs from the spec and why, and open questions.

Start with reading and a short plan for step 1. Wait for my yes before you write code.
