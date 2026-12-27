---
name: icon-premium-ui
description: Design, review and improve iCON Store Flutter UI using premium mobile design standards, consistent branding, responsive layouts and high-performance Flutter architecture.
---

# iCON Premium UI Design System

## 1. Objective

Create a premium, distinctive and user-friendly mobile
e-commerce experience.

Use UI/UX Pro Max and Mobile Design skills when available.
Follow iCON branding and existing architecture when their
general recommendations conflict with project requirements.

Do not create generic AI-generated interfaces.

The approved design is `docs/new_ui/DESIGN-SPEC.md`, with pictures in
`docs/new_ui/reference/`. It wins over this file. How the code is laid out is in
`mobile/icon_app/icon_app/icon_customer/docs/design_system.md`.

## 2. Brand Identity

The palette is `AppPalette.midnightNavyTangerineLight`: navy, one orange, white.

Navy, buttons: #1A3263
Navy blocks: gradient #16284C to #0B1430
Orange text: #C2410C
Orange graphics (ring, tab line, progress): #F4631E, never as text on white
Page and cards: #FFFFFF
Tile and field fill: #F5F7FC
Text: #111C36
Quiet text: #4A5670, #5F6B87
Quiet text on navy: #C3CCDF
Hairline: #E4E9F3
Success and savings only: #0B7A55

`lib/theme/app_palette.dart` is the source of truth; this list mirrors it. The
app was dark green and lime before. Do not bring those colours back.

Ask for a role (`context.colors.textPrimary`), never for a hex value.
Do not introduce new brand hex values.

Use pure white page backgrounds.
Card tints come from the server.
Never show a white box on navy: a transparent photo floats, any other stands on a
white card.
No shadows, except under the hero card and under a transparent product photo.

## 3. Typography

Headings: Instrument Sans 600.
Everything else, and every price: Inter. Instrument Sans has no rupee sign.

Product name on its page: 32 / 38
Hero title: 28 / 32
Exchange step title: 26 / 32
Home section title: 22 / 28
Section title inside a page: 20 / 26
Category tile title: 17 / 22
Product name on a card: 15 / 20
Body: 14 / 20
Small text: 12 / 16 or 13 / 18

Use the roles in `context.text`. Sizes are written in `app_typography.dart` only.
Sentence case, no all-caps labels.
Support text size up to 1.6. Never cut a price short.

## 4. Layout and Spacing

Use a consistent spacing scale:
4, 8, 12, 16, 20, 24, 32 dp.

Page gutter: 20 dp (`AppSpacing.page`)
Between home sections: 36 dp
Between cards: 12 dp
Tile and panel radius: 20 dp
Hero card radius: 26 dp
White sheet over navy: radius 28 dp, overlapping by 28 dp
Buttons: fully rounded, 44 dp high, 52 dp in the sticky bar
Tap area: at least 48 x 48 dp

Use responsive constraints instead of rigid screen dimensions.

## 5. Product Cards

Maintain consistent:
- Product image container dimensions
- Image proportions
- Product title heights
- Condition badge placement
- Storage information
- Price alignment
- Discount badge placement
- Wishlist button placement
- Cart button placement

Preserve product image aspect ratios.
Use transparent images on colored category cards.
Never distort product images.

## 6. Homepage

The order of the home page comes from Odoo (`docs/DYNAMIC_HOME_BUILDER.md`). Draw
the sections the server sends, in its order, and skip any the app does not know.
Do not fix an order in the app.

Any new server field may be missing. The page must still look right.

Use real catalog and promotion data.
Never invent a price, discount, stock level, count, warranty or sales figure.

## 7. Product Conditions

Use consistent customer-facing labels:
- Brand New
- iCON Renewed
- Pre-Owned

Explain that iCON Renewed means certified refurbished
where necessary.

Use distinct and consistent condition badge colors.

## 8. Navigation

Provide intuitive mobile navigation.

Avoid unnecessary duplicate navigation and actions.
Use identifiable icons and meaningful labels.
Respect safe areas and system navigation insets.
Ensure floating navigation does not hide content.

## 9. Animations

Use subtle and purposeful animations.

The only looping effect is one soft light behind a phone (`SoftGlow`).
No rings, ribbons, coins or floating shapes.
Take durations from `AppMotion`.
No loop when the phone asks for reduced motion.

## 10. Flutter Architecture

Preserve existing MVVM architecture.
Continue using Provider for state management.
Prefer Consumer and Selector for targeted rebuilds.
Keep business logic outside UI widgets.
Do not unnecessarily use setState for shared state.

No raw colours, sizes, shadows or durations outside `lib/theme/`.
`tool/check_theme_tokens.sh` must pass, and no number in its baseline may go up.

Reusable components are in `lib/ui/components/`.
Keep screen-specific widgets in their respective folders.
`IconPalette`, `IconColors`, `IconType` and `LegacyColors` are deprecated. Do not
add a use.

## 11. Performance

Use const widgets where possible.
Use lazy-loading lists, grids and slivers.
Cache network images appropriately.
Avoid unnecessary widget rebuilds.
Avoid expensive intrinsic layouts and nested scrolling.
Preserve smooth scrolling performance.
Do not introduce unnecessary packages.

## 12. Safety and Compatibility

Preserve all existing functionality.
Preserve Odoo API integrations.
Do not modify backend models or database schemas.
Do not remove features without explicit approval.
Do not change actual product or pricing data.
Do not redesign unrelated screens.

## 13. UX Quality

Support:
- Loading and skeleton states
- Empty states
- Error states
- Retry actions
- Accessible touch targets
- Android and iOS layouts
- Small and large phone screens
- Text size 1.0 and 1.6, at 360 and 412 dp wide

## 14. Workflow

Before changing an existing screen:

1. Inspect the existing widgets and architecture.
2. Identify visual and usability issues.
3. Apply UI/UX Pro Max recommendations where suitable.
4. Apply Mobile Design recommendations.
5. Enforce the iCON design system.
6. Implement focused improvements.
7. Run dart format, flutter analyze, tool/check_theme_tokens.sh and the tests.
8. Report changed files and remaining issues.
