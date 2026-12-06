# iCON Customer — Design System and Decisions

The design contract for the Flutter customer app. A future session should be
able to read this file and know what the system is, what was decided, why, and
what is deliberately still open.

Written against the `mobile-design-review` / `mobile-redesign-app` method
(rubric, tells catalog, redesign protocol). That method is written for React
Native / Expo; this app is Flutter, so the ten rubric categories and the tell
catalog carry over, and the grep checklist was re-expressed in Dart. Where a
tell does not translate, it says so below.

- **Mode:** preserve. The brand is good and the app is deployed; the job is to
  enforce the system that already exists, not to replace it.
- **Audit artefact:** `design-baseline.json` (30 findings, impact-rated, with
  statuses and the ones explicitly dismissed).
- **Last run:** 2026-12-06. Design Score **B**, AI Slop Score **A**
  (from C+ / A−).

---

## 1. The reads

**Dial reading as built:** EXPRESSION moderate, MOTION restrained, DENSITY
comfortable. Dark green and lime on pure white; one accent; generous white
space; short, purposeful animation. This is the starting point and it is
deliberately unchanged.

**Platform posture:** unified brand, not per-platform. One visual language on
Android and iOS, with platform floors respected (48dp taps, Material ripple,
system back).

**Voice:** plain, concrete, second person. "Pay once it works", "Meet in a
public place, check the phone before paying". No exclamation marks, no
em-dashes in UI strings, sentence case everywhere including buttons.

---

## 2. Where the system lives

| Concern | File | Notes |
|---|---|---|
| Colour values | `lib/core/colors/app_colors.dart` | The single source of truth |
| Colour aliases | `lib/core/design.dart` (`IconPalette`) | Delegates to `AppColors` |
| Legacy colour names | `lib/core/theme.dart` (`IconColors`) | **Deprecated layer** — see §3 |
| Spacing, radius, size, type | `lib/core/design.dart` | `IconSpace`, `IconRadius`, `IconSize`, `IconType` |
| Context-aware tokens | `lib/core/design.dart` (`IconDesign`) | `ThemeExtension`, light + dark |
| Themes | `lib/core/theme.dart` | `buildTheme()`, `buildDarkTheme()` |
| Motion | `lib/core/motion.dart` | Durations + curves, honours reduced motion |
| Primitives | `lib/common/widgets/design/` | Header, nav, states, product, merchandising |

### The scales

- **Spacing** — 4dp scale: `xs 4 · sm 8 · md 12 · lg 16 · xl 20 · xxl 24`.
  Screen gutter is **16** everywhere (`IconSpace.screen`); scrolling bodies use
  `IconSpace.listPad`. Before that existed the forms sat on 20 and the lists on
  16, a 4dp mismatch you only notice when navigating between them.
- **Radius** — `sm 8 · md 12 · lg 14 · xl 16 · xxl 20 · pill 999`. Cards 16,
  fields 14, chips stadium.
- **Type** — one family (Inter, bundled, OFL), nine roles: `page · section ·
  title · product · price · priceWas · body · caption · badge · button ·
  label`. Nothing fixes a `textScaler`, so Dynamic Type works.
- **Tap floor** — `IconSize.minTap = 48`. Android's Material floor, and it
  clears iOS's 44pt, so one number serves both. **This is the hit area, not the
  paint.** A 36dp pill is fine as long as what accepts the tap is 48.

---

## 3. Decisions taken in this pass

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

---

## 4. The Nav Read (as built)

```
Launcher ─ splash ─ onboarding (first run) ─┬─ staff  → Jobs
                                            └─ customer → MainShell

MainShell  bottom tabs: Home · Search · Profile
  └ Home  ServiceBar: Store · Marketplace · Repair
      ├ Store        bottom bar: Home/Search/Profile  (the shell's own)
      ├ Marketplace  bottom bar: Browse · Chats · (+) · My ads · Saved  ← REPLACES it
      └ Repair       bottom bar: none                                   ← REMOVES it

Pushed (no deep links, no named routes — imperative Navigator.push throughout):
  product list · product details · cart · checkout · login
  listing details · post listing · chat thread · location picker
  orders · order detail · repairs · repair detail · notifications
  stores · profile · my listings

Built and UNREACHABLE (FINDING-029):
  sell start → sell variant → sell questions → sell quote → sell booking
  sell requests → sell request detail
```

**This is the app's weakest area and it is deliberately unchanged in this pass.**
Navigation restructuring is approval-gated by the method, and the gate has not
been passed. See `MOBILE-NAV-PROPOSAL.md` for the current-vs-proposed diff.

---

## 5. Open, and why

| Finding | Impact | Why it is still open |
|---|---|---|
| `001` three different bottom bars | high | Navigation — gated, see the proposal |
| `029` sell flow unreachable | high | Navigation — gated, see the proposal |
| `002` "Profile" tab opens "Account" | medium | Touches the tab bar; folded into the proposal |
| `003` no named routes or deep links | medium | Architectural; belongs with the nav work |
| `009` type scale is the minority | high | 257 ad-hoc `fontSize` + 208 ad-hoc `TextStyle` against 77 `IconType` uses. Mechanical but large; a run of its own |
| `011` dark mode unreachable | high | `buildDarkTheme()` is complete; `themeMode` is pinned to light because screens name static light colours. §3.1 was the precondition; the migration to `IconDesign.of(context)` is the next run |
| `006` Search tab ~75% empty | medium | Needs product input on what belongs there (recents? trending?) |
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

Rubric re-run against the shipped code. 14 of 30 findings closed.

| Category | Before | After | What moved |
|---|---|---|---|
| navigation | D | D | Nothing — gated behind the proposal |
| anatomy | C | B | Chips hug their labels; headings get their width |
| typography | D | B | The scale is coherent; adoption (`009`) is the next run |
| color | C | B | One name per colour; dark mode still unreachable (`011`) |
| surfaces | A− | A− | Gallery scrim added; icon-chip rows (`015`) remain |
| states | A− | A− | Retry meets the tap floor; two generations remain (`017`) |
| interaction | C | A | Tap targets, the search hint, haptics |
| forms | C | A− | Autofill, keyboard types, the next/done chain |
| performance | A | A | Unchanged |
| copy | C+ | A− | Sentence case, em-dashes, "Nearby", error wording |

**Design Score: B** (raw 3.2). It is *capped* at B, not earned at B — the
method holds the score at B while any high finding is open, and four are
(`001`, `009`, `011`, `029`). Two of those four are the gated navigation work.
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

1. `flutter analyze` clean; `flutter test` green (149 tests, incl. a UI smoke suite).
2. Gutter is `IconSpace.screen`; gaps come from the 4dp scale.
3. Text styles come from `IconType`. No ad-hoc `fontSize`.
4. Colours come from `IconDesign.of(context)` where the widget is new.
5. Every tappable thing is ≥48dp of hit area.
6. The screen has loading, empty and error states, and a refresh if it has a list.
7. Check it at 1.3x text scale and at 320dp width before calling it done.
8. No fixed-height boxes around scalable text.
