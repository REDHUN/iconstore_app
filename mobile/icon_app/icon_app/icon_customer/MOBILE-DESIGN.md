# iCON Customer — Design System and Decisions

What was decided about the Flutter customer app, why, and what is deliberately
still open.

> **Read this first.** The app was redesigned in December 2026. Colour, type,
> spacing and motion now follow `docs/new_ui/DESIGN-SPEC.md` at the root of the
> repository, and `docs/design_system.md` says where each value lives. Sections
> 1, 2 and 7 below are up to date. **Sections 3 to 6 are the record of the review
> of 2026-12-06**, before the redesign: the rules in them still hold, but the
> green and lime, the 16 gutter, the one typeface and the file names they mention
> are history. Where an old name appears, use the table in section 2.

Written against the `mobile-design-review` / `mobile-redesign-app` method
(rubric, tells catalog, redesign protocol). That method is written for React
Native / Expo; this app is Flutter, so the ten rubric categories and the tell
catalog carry over, and the grep checklist was re-expressed in Dart. Where a
tell does not translate, it says so below.

- **Audit artefact:** `design-baseline.json` (32 findings, impact-rated, with
  statuses and the ones explicitly dismissed).
- **Last review:** 2026-12-06, in two passes. Design Score **B**, AI Slop Score
  **A** (from C+ / A−). The second pass was the navigation work, approved by
  the user after the diff in `MOBILE-NAV-PROPOSAL.md`.

---

## 1. The reads

**Dial reading as built:** EXPRESSION moderate, MOTION restrained, DENSITY
comfortable. Navy and white with one orange accent; generous white space; a tall
navy block with a white sheet over it at the top of the home, product and
exchange pages. The only thing that loops is one soft light behind a phone.

**Platform posture:** unified brand, not per-platform. One visual language on
Android and iOS, with platform floors respected (48dp taps, Material ripple,
system back).

**Voice:** plain, concrete, second person. "Pay once it works", "Meet in a
public place, check the phone before paying". No exclamation marks, no
em-dashes in UI strings, sentence case everywhere including buttons.

---

## 2. Where the system lives

| Concern | File | It used to be |
|---|---|---|
| Colour values | `lib/theme/app_palette.dart` | `lib/core/colors/app_colors.dart` |
| Colour roles | `context.colors` (`AppColors`) | `IconPalette`, `IconColors`, `IconDesign` |
| Type | `context.text` (`app_typography.dart`) | `IconType` |
| Spacing, size, radius | `AppSpacing`, `AppSize`, `AppRadius` | `IconSpace`, `IconSize`, `IconRadius` |
| Theme | `lib/theme/app_theme.dart` | `lib/core/theme.dart` |
| Motion | `AppMotion` | `lib/core/motion.dart` |
| Components | `lib/ui/components/` | `lib/common/widgets/design/` |

Most names on the right still compile. They are aliases of the ones on the left,
and are **deprecated**.

### The scales

- **Spacing** — a 4 dp scale. Screen gutter **20** everywhere
  (`AppSpacing.page`); scrolling bodies use `AppSpacing.listPad`.
- **Radius** — tiles and panels 20, hero card 26, the sheet over navy 28, chips
  and bar buttons pills.
- **Type** — Instrument Sans 600 for headings, Inter for everything else and for
  every price. Nothing fixes a `textScaler`, so Dynamic Type works.
- **Tap floor** — `AppSize.minTap = 48`. Android's Material floor, and it
  clears iOS's 44pt, so one number serves both. **This is the hit area, not the
  paint.** A 36dp pill is fine as long as what accepts the tap is 48.

---

## 3. Decisions taken in the review of 2026-12-06

### 3.1 One name per colour (`FINDING-012`)

The palette had grown a second name for nearly every value. The body grey
`#6B7280` alone was reachable seven ways: `AppColors.textSecondary`,
`.textBody`, `.textMuted`, `.headerMuted`, `IconPalette.textSecondary`,
`IconColors.body`, `IconColors.muted`.

Fourteen pure aliases were deleted and their 134 call sites moved to the
canonical token:

```
textBody, textMuted, headerMuted -> textSecondary
ink, headerInk                   -> textPrimary
headerGreen                      -> primary
headerBorder                     -> border
headerTrack, surfaceFill         -> fill
surfaceMuted                     -> imageBackground
headerSurface                    -> background
secondary                        -> accentSoft
textMutedOnDark                  -> mutedOnDark
inkSoft                          -> primarySoftDark
```

**`AppColors.white` is deliberately kept.** It means "content on a dark
surface", which is a different intent from the white page ground even though
the value matches. Collapsing it would lose the only signal that tells you
which `#FFFFFF` must flip in dark mode and which must not.

**Rule going forward:** `AppColors` holds values. `IconPalette` is the alias
surface for them. `IconColors` is **deprecated** — do not add to it; prefer
`IconDesign.of(context)` in new widgets so dark mode can reach them.

### 3.2 Chips size to their label (`FINDING-019`)

A Flutter `Container` given an `alignment` expands to fill the width it is
offered, and `Wrap` offers each child the whole line. Every `Pill` therefore
rendered at the full row width — **measured at 800px against a ~150px label** —
so the `Wrap` stacked them one per row. Eight call sites were affected,
including the repair and sell booking **time-slot pickers** and the
post-a-listing storage and age pickers.

`IntrinsicWidth` now pins the paint to the label; the alignment only centres
vertically inside the 36dp minimum. `test/pill_layout_test.dart` holds the
contract: hugs its label, keeps the 48dp floor, several share a row.

**Rule:** a chip or pill inside a `Wrap` must never set `alignment` on a
sizing container without constraining width.

### 3.3 One search hint at a time (`FINDING-020`, `FINDING-010`)

The rotating hint cross-faded outgoing and incoming phrases over the same 300ms
window, so for about a third of a second in every 2.6s cycle the store home's
most prominent control painted two legible labels on top of each other.

One curve now sequences both halves: `AnimatedSwitcher` drives the outgoing
child with the same animation reversed, so an `Interval(0.55, 1.0)` on opacity
holds the incoming phrase back until the outgoing one has cleared. The fixed
20dp `SizedBox` went with it — it sliced descenders off at a 1.3x text scale.

**Rule:** never wrap scalable text in a fixed-height box.

### 3.4 Section headings get the space they need (`FINDING-008`)

Title, count and the gap before the action were three `flex: 1` children of one
`Row`. Flex space divides evenly, so the title was capped at a third of the row
however short the count was: "Best deals today" rendered as "Best deals t…" on
an ordinary 411dp phone.

One tight `Expanded` owns the left side; inside it the count takes its intrinsic
width and the title takes the rest.

**Rule:** in a heading row, exactly one child is tight. A `Spacer` next to a
`Flexible` is a bug.

### 3.5 Errors look like errors (`FINDING-013`)

`showMessage`'s failure branch used brand dark green, so "Enter a valid 10 digit
mobile number" was the same colour as "Profile saved". It now uses
`IconPalette.error`.

**Rule:** `success` → `IconColors.success`; everything else → error. Green is
confirmation, never correction.

### 3.6 Forms autofill (`FINDING-021`, `FINDING-022`)

27 text fields carried 2 `autofillHints` and there was no `AutofillGroup`
anywhere; the OTP login was the only part of the app that could fill itself.

The address block is one `AutofillGroup` (`streetAddressLine1/2`,
`addressCity`, `postalCode`) with word capitalisation and a next/done chain.
Profile name and email carry their hints and join the group. The listing phone
field gets `telephoneNumberNational`. The server dialog gets a URL keyboard with
autocorrect and capitalisation off.

**No field names, validators or controllers changed**, so autofill and analytics
still match what they matched before.

**Rule:** every input declares `keyboardType`, `autofillHints` and
`textInputAction`. Multi-field forms sit in an `AutofillGroup`.

### 3.7 Other closed findings

- **`FINDING-005`** The listing gallery is full-bleed on purpose, which put the
  clock and battery on whatever a seller photographed. A scrim now covers the
  status bar and control row and fades out before the photo.
- **`FINDING-018`** `IconInlineError`'s Retry was 32dp, under this system's own
  48dp floor — and it is the only way out of a section that failed to load.
- **`FINDING-024`** Sentence-casing backend spec keys rendered `os` as "Os".
  Known acronyms stay uppercase.
- **`FINDING-025`** A seller in your own town rendered as "0 m". Under 100m the
  card now says "Nearby"; the geocoding is not precise enough for the number to
  mean anything. "Nearby" is longer than "0 m", so on a narrow card it pushed
  the age into an ellipsis. Splitting place and age into two Texts so the age
  always survived overflowed the row instead -- `ui_smoke_test` caught it. The
  line stays a single ellipsising Text: an ellipsis is a reading problem, an
  overflow is a broken screen. Logged as `FINDING-030`.
- **`FINDING-027`, `FINDING-028`** "View More" → "View more"; five em-dashes in
  UI strings replaced. En-dashes in ranges ("6–12 months") are correct and stay.
- **`FINDING-032`** The device-picker brand grid painted its first tile dark
  and forced the logo white with a `srcIn` filter. The emphasis marked nothing
  — the first brand is not selected or recommended — and `srcIn` flattens any
  logo that is not a transparent glyph into a solid white rectangle, which is
  what Apple's became. Every brand is drawn the same way now.

### 3.8 One bottom bar (`FINDING-001`, `002`, `006`, `029`)

The navigation pass, approved separately. See §4 for what changed and
`MOBILE-NAV-PROPOSAL.md` for the diff that was approved.

---

## 4. The Nav Read (as built)

> Since the redesign the Store / Marketplace / Repair tabs are back above the
> three services, drawn as folder tabs. They and the bottom bar move the same
> state, so the two cannot disagree.

One bottom bar, always present, never swapped.

```
Launcher ─ splash ─ onboarding (first run) ─┬─ staff  → Jobs
                                            └─ customer → MainShell

MainShell  [ Store · Market · Repair · Sell · Account ]   ← one bar, always

Store    → product list → product details → cart → checkout → (login gate)
         → search (header) · notifications · cart
Market   → listing details → chat thread
         → chats (header) · post ad (header, or the banner above the fold)
Repair   → brand → model → issues → booking → repair detail
         → my repairs (header)
Sell     → variant → questions → quote → booking
Account  → Your activity: orders · ads · saved · sell requests · repairs
         → More: notifications · find a store · server · log out
         → profile (edit)
```

Still imperative `Navigator.push` throughout: no named routes and no deep
links (`FINDING-003`, section D of the proposal, deliberately deferred).

### What changed, and why

The bottom of the screen used to mean three different things: Store had the
shell's three tabs, Marketplace replaced them with five of its own plus a lime
(+), and Repair removed the bar altogether. Moving between services changed
the navigation model under the user, and the Trunk Test failed on "where am I"
and "how do I get to my account". The three services were never tabs of one
thing and a mode of another. They are top-level destinations now.

- **The segmented ServiceBar is gone.** Its three options are tabs 1–3.
- **The market's five-tab bar is gone.** Chats and posting an ad are header
  actions; my ads, saved and sell requests are per-user lists, so they sit
  with the other per-user lists under Account.
- **The Search tab is gone.** Every service already has its own search field,
  and a global tab that only searched the Store was misleading.
- **"Profile" now reads "Account"**, which is what the screen it opens is
  called (`FINDING-002`).
- **Sell has a front door** (`FINDING-029`). The whole branch — start,
  variant, questions, quote, booking, plus the requests list and its detail —
  was built, wired, backed by Odoo screens and advertised on the login screen,
  and nothing anywhere in `lib/` constructed it.

Nothing persisted changed: Store, Market and Repair keep service ids 0/1/2, so
the launcher still reopens where the user left off, and saved ads, cart and
auth live in `MarketState`, `CartState` and `AuthState`, untouched.

### What the live pass caught and the suite did not (`FINDING-031`)

Saved and Chats had been tabs inside `MarketScreen`'s `Scaffold` and had none
of their own. Promoted to pushed routes, they drew with no `Material`
ancestor: black, with Flutter's yellow debug underline on every line of text.
A missing `Material` throws nothing, so `expect(takeException(), isNull)` was
perfectly happy. Only looking at the screen found it.

There is now a test asserting that every screen pushed as a route brings its
own `Scaffold`. It caught the second instance immediately. **A screen that
was a tab and becomes a route is the case to check by eye.**

---

## 5. Open, and why

| Finding | Impact | Why it is still open |
|---|---|---|
| `003` no named routes or deep links | medium | Section D of the nav proposal. The destinations only settled with this pass; a router is its own change |
| `009` type scale is the minority | high | 257 ad-hoc `fontSize` + 208 ad-hoc `TextStyle` against 77 `IconType` uses. Mechanical but large; a run of its own |
| `011` dark mode unreachable | high | `buildDarkTheme()` is complete; `themeMode` is pinned to light because screens name static light colours. §3.1 was the precondition; the migration to `IconDesign.of(context)` is the next run |
| `007` single-result grids leave dead space | medium | Needs a layout decision, not a bug fix |
| `015` icon-chip rows (tell 4) | medium | Account and Repair lead every row with a tinted square; the Repair tints are outside the palette. A recomposition, not a token change |
| `016` three step-marker styles on Repair | polish | — |
| `017` two generations of state widgets | medium | `ErrorView`/`ShimmerList` vs `IconErrorState`/`IconSkeletonLoader`. Both work; pick one and migrate |
| `023` phone input unformatted | medium | Placeholder shows "98765 43210", input shows "9876500104" |
| `026` Terms / Privacy are not links | medium | **Needs real URLs** — none exist in the codebase and inventing them would be worse than the current state |
| `004` Server row in Account | polish | **Product decision, not a defect.** The developer guide tells field testers to set a LAN address here, so it was left working |
| `030` long place name cuts the ad's age | polish | The card's meta line is one ellipsising row. The fix is how much width the card gives it, which is a card layout change, not a string change |
| `014` launch icon off-brand | polish | The native launch screen is black with a blue underline against a dark-green-and-lime brand. An asset change |

### Not app bugs — data to fix in Odoo

- `"Alapuzha"` in listing records vs `"Alappuzha"` in the location header.
- `"Under 10k"` vs `"Under 15K"` category names.
- Product imagery is inconsistent: clean studio cut-outs next to a hand-held
  shop photo with Korean text on it. On a refurbished-phone store, photo
  consistency is a trust signal.
- The store home banner is purple Apple marketing art; the brand's green and
  lime appear nowhere above the fold.

### The delta, by category

Rubric re-run against the shipped code. 20 of 32 findings closed.

| Category | Before | After | What moved |
|---|---|---|---|
| navigation | D | A− | One bar everywhere; the sell flow reachable; the tab label matches its screen. `003` (routing) is all that is left |
| anatomy | C | A− | Chips hug their labels; headings get their width; the empty Search tab is gone rather than filled |
| typography | D | B | The scale is coherent; adoption (`009`) is the next run |
| color | C | B | One name per colour; dark mode still unreachable (`011`) |
| surfaces | A− | A− | Gallery scrim; the arbitrary dark brand tile removed; icon-chip rows (`015`) remain |
| states | A− | A− | Retry meets the tap floor; two screens given the Scaffold they were missing; two generations of state widgets remain (`017`) |
| interaction | C | A | Tap targets, the search hint, haptics |
| forms | C | A− | Autofill, keyboard types, the next/done chain |
| performance | A | A | Unchanged |
| copy | C+ | A− | Sentence case, em-dashes, "Nearby", error wording |

**Design Score: B** (raw 3.5, up from 3.2). Still *capped*, not earned: the
method holds the score at B while any high finding is open, and two are —
`009` (type-scale adoption) and `011` (dark mode). Both are mechanical runs
of their own, and neither is a navigation problem any more.
**AI Slop Score: A** — every tell-mapped finding is closed.

---

## 6. What the app already gets right

Worth recording so a later pass does not "fix" it:

- **States are genuinely good.** Skeletons shaped like their content, not
  spinners. Empty states with brand illustration, explanation and one action.
  `IconErrorState` distinguishes offline from server failure, because the user
  can only act on the first.
- **Token discipline** — zero inline hex in screens, exactly one stray Flutter
  `Colors.*` in 29,000 lines.
- **No slop tells** — no emoji, no indigo/gradient pipeline, no
  `ScrollView`-of-`map` (26 builder-based lists), no magic `paddingTop`, no
  centred data screens.
- **Variant selectors on the product page** show price deltas and sold-out
  state per option. Better than most commerce apps.
- **The OTP login** is correct: right keyboard, right autofill, a test-mode
  affordance, staff login tucked away.
- **Grouped settings** with the destructive action last and in red.

---

## 7. Checks before shipping a screen

1. The four commands in `docs/design_system.md` section 11 pass.
2. Gutter is `AppSpacing.page`; gaps come from the 4 dp scale.
3. Text styles come from `context.text`. No ad-hoc `fontSize`.
4. Colours come from `context.colors`. No raw values outside `lib/theme/`.
5. Every tappable thing is ≥48dp of hit area.
6. The screen has loading, empty and error states, and a refresh if it has a list.
7. Check it at 1.6x text scale and at 360dp width before calling it done.
8. No fixed-height boxes around scalable text.
