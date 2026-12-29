# iCON motion & illustration guide

How the animated layer of the customer app is put together, and how to change it
without unpicking anything.

Written for Flutter developers working in `icon_customer`.

> The redesign of December 2026 changed the app from green and lime to navy and
> orange, and added the soft lights and three small icon animations as Lottie
> files (`assets/lottie/`, drawn by `SoftGlow` and `MotionGlyphButton`). The
> splash is one too: see §5. New code takes its durations from `AppMotion` in `lib/theme/`. The empty and
> error pages have new pictures that stand still: see §4. The other illustrations
> described below have **not** been redrawn: they are still green and lime.

---

## 1. What exists

| Piece | Where |
|---|---|
| Motion tokens (durations, curves, reduced-motion helpers) | `lib/core/motion.dart` |
| Design tokens (colour, type, spacing) | `lib/core/design.dart` — see `design_system.md` |
| Illustration source (generator) | `tool/generate_illustrations.py` |
| Illustration output (SVG) | `assets/illustrations/`, `assets/branding/` |
| Reusable animated widgets | `lib/common/widgets/animations/` |
| Splash | `lib/screens/splash/`, measurements in `lib/theme/app_splash.dart` |
| Onboarding | `lib/screens/onboarding/`, measurements and movement in `lib/theme/app_welcome.dart` |
| Onboarding completion flag | `AppPrefs` in `lib/core/app_prefs.dart` |

Only one new dependency was added: `flutter_svg`. Everything that moves is a
native Flutter animation (`AnimationController`, `CustomPainter`, implicit
animations). There are **no `.riv` or `.json` animation files** — see §7.

---

## 2. Motion tokens

Never hard-code a duration or a curve in a screen. Use `Motion`:

```dart
AnimatedContainer(
  duration: motionOf(context, Motion.micro),   // 200ms, or 0 under reduced motion
  curve: Motion.enter,                         // easeOutCubic
  ...
)
```

| Token | Value | Use for |
|---|---|---|
| `Motion.feedback` | 130 ms | button press / release |
| `Motion.micro` | 200 ms | chips, hearts, badges, switches |
| `Motion.screen` | 300 ms | route and page transitions |
| `Motion.card` | 380 ms | a card or row arriving |
| `Motion.illustration` | 650 ms | an illustration settling |
| `Motion.success` | 1100 ms | confirmation sequences |
| `Motion.loopFast/Medium/Slow` | 3 / 4.5 / 6 s | decorative loops |
| `Motion.stagger` | 70 ms | gap between staggered items |

Curves: `Motion.enter` (easeOutCubic), `Motion.move` (easeInOutCubic),
`Motion.pop` (easeOutBack — use sparingly), `Motion.springy`, `Motion.loop`.

**To retime the whole app**, change the constants here. Nothing else needs to
be touched.

### Reduced motion

`reducedMotion(context)` reports the platform setting (iOS *Reduce Motion*,
Android *Remove animations*). `motionOf(context, d)` collapses a duration to
zero when it is on. Every widget in `lib/common/widgets/animations/` already honours it:
illustrations render in their resting pose, confetti does not draw, entrances
return their child directly.

---

## 3. Illustrations

### How they are built

Illustrations are **generated**, not hand-edited. `tool/generate_illustrations.py`
draws the SVG files from shared primitives (`limb`, `head`, `torso`, `phone`,
`spark`), so every character has the same stroke weight, palette and
proportions.

```bash
cd mobile/icon_app/icon_app/icon_customer
python tool/generate_illustrations.py
```

Editing an SVG by hand works, but the next run of the generator overwrites it.
Change the generator instead.

The palette lives at the top of the generator and mirrors `IconPalette` in
`lib/core/design.dart`: `DARK #0D3225` (primary), `GREEN #2E6B52` (mid green,
garments), `LIME #C8F531` (accent), `CREAM #F2FBD6` (soft accent surface),
`INK #111111`, `MIST #EAEAEA` (border), `SLATE #9CA3AF`, `SKIN #EBC9A6`.

**Those are the colours of the old look.** `IconPalette` has since moved to navy
and orange and the generator has not, so running it as it is writes green
pictures again. Changing its palette is a design decision that has not been made.

Keep the two in step. The illustrations sit on the app's own screens, so a
near-miss between the two palettes reads as two brands rather than one: change
a value, run the generator, commit the regenerated SVGs.

`ORANGE` is an alias of `GREEN` in the generator. The
`prop_spark_orange.svg` file name is kept because widgets reference it; only
its fill changed.

> **Watch out:** paths are built by string formatting, so a negative width can
> emit `h--4` and `flutter_svg` will silently drop the *entire file*. The
> generator clamps corner radii for this reason. After changing geometry, run
> the SVG sanity check in §8.

### How they animate

A scene is a **stack of layer files**, each with its own entrance and loop.
`AnimatedIllustration` composes them:

```dart
AnimatedIllustration(
  aspectRatio: 1.07,
  playKey: 'scene-2',                    // changing this replays the entrance
  layers: const [
    IllustrationLayer('assets/illustrations/onboarding/bg_shop.svg',
        widthFactor: 0.98, entrance: LayerEntrance.scale),
    IllustrationLayer('assets/illustrations/props/prop_phone.svg',
        center: Offset(0.62, 0.45), widthFactor: 0.17,
        entrance: LayerEntrance.rise, loop: LayerLoop.float,
        delay: 0.45, amplitude: 0.03),
  ],
)
```

- `center` — the layer's centre, in fractions of the illustration box.
- `widthFactor` — width as a fraction of the box; height follows the SVG.
- `entrance` — `fade`, `rise`, `fall`, `scale`, `slideLeft`, `slideRight`.
- `delay` — **0…1, a fraction of the entrance timeline**, not a duration.
- `loop` — `none`, `float`, `drift`, `spin`, `pulse`.
- `amplitude` — loop travel, in fractions of the box's short side (0.02–0.035
  reads as "gentle"; past 0.05 it starts to distract).
- `phase` — offsets a loop so siblings do not move in lockstep.

Loops run off a single repeating controller and stop when the screen is not
visible (they are driven through `TickerMode`). The whole stack sits in a
`RepaintBoundary`.

### Adding a scene

1. Draw the pieces in `tool/generate_illustrations.py` and regenerate.
2. If the folder is new, add it to `pubspec.yaml` under `flutter: assets:`.
3. Compose the layers where you need them.

---

## 4. The reusable widgets

| Widget | What it does |
|---|---|
| `AnimatedIllustration` | layered SVG scene with entrances and loops |
| `AnimatedPressable` / `BrandButton` / `BrandTextButton` | spring press feedback + light haptic |
| `AnimatedPageIndicator` / `SteppedPageIndicator` | dot that stretches into a pill |
| `AnimatedEntrance` | fade-and-lift with a capped stagger |
| `AnimatedEmptyState` / `AnimatedErrorView` | the 7 empty and 2 error pages; nothing in them moves |
| `AnimatedSuccessView` / `SuccessCheck` / `Confetti` / `SuccessPulse` | confirmations |
| `AnimatedFavouriteButton` | heart with an overshoot on favouriting only |
| `AnimatedCartBadge` | count bubble that pops when the count rises |

Loading skeletons already existed: use `Shimmer` / `ShimmerBox` in
`lib/widgets/shimmer.dart` rather than adding a second shimmer.

### Empty and error pages

`EmptyStateKind` names nine: seven with nothing to show, `noInternet` and
`serverError`. Each has a picture and default words. Override the words when the
screen knows more:

```dart
AnimatedEmptyState(
  kind: EmptyStateKind.search,
  message: 'Nothing matched "$query".',
  actionLabel: 'Clear filters',
  onAction: _clearFilters,
)
```

**For an error, use `IconErrorState(error: ..., onRetry: ...)`** and never choose
the kind yourself. It says "No connection" only when the server could not be
reached (`ApiException.isOffline`), and "Something went wrong" for the rest, with
the server's own words when it sent any.

- **The look** is that of the empty cart: `RoundLight` and `LightWords` in
  `lib/screens/shell/widgets/light_empty.dart`. The measurements and the pictures
  are in `lib/theme/app_states.dart`. A thing is in the middle of its light; the
  boy of the two errors stands on the foot of his.
- **The room.** `PictureOverWords` gives the words their room first. The picture
  gets smaller, down to a light of 110, and then goes. Words that still do not fit
  scroll. In a page that scrolls, put it in
  `SliverFillRemaining(hasScrollBody: false)`, so that it is in the middle of what
  is left.
- **Trying again.** Return the future from `onRetry`, as `vm.load` does. Until it
  ends a second tap does nothing, and where the error is still in view its button
  says "Trying...".
- **A screen reader** reads the title and the sentence as one, and an error by
  itself when it appears.
- **A new kind**: add its picture to `AppStates` and its words to `_specs`. Every
  file has some clear room round the drawing, so its height is set there too.

### Confirmations

`AnimatedSuccessView` is a full screen: illustration, confetti, summary card,
one primary action. **Push it only after the backend confirms**, which is how
the three wired flows do it:

| Flow | File |
|---|---|
| Order placed | `_CheckoutScreenState._place` in `shop_screen.dart` |
| Listing published | `post_listing_screen.dart` (new ads only; an edit just saves) |
| Repair booked | `repair_flow.dart` |

For something smaller — a sheet, a dialog — use `SuccessPulse`.

---

## 5. Splash and onboarding

`SplashScreen` lasts 1.8 s and calls `onFinished` only when **both** that time
is over and `ready` is true. `_LauncherView` in `main.dart` holds it there until
`AuthState` has restored the session and the onboarding flag has been read, so
there is never a flash of the wrong screen.

| From | What happens |
|---|---|
| 0 | The plain ground, `AppSplash.ground`. The sky fades in over 300 ms |
| 0 – 1.8 s | The logo draws itself once, then rests: `assets/lottie/splash_logo.json` |
| 1.45 s | "Buy · Sell · Repair" fades in over 400 ms |
| 1.8 s | The app opens, if it is ready |
| 2.5 s | If it is not, a thin moving line shows until it is |

- The logo's file is read when the splash opens. If it is ready late, the logo
  comes in where it would have been by then; the splash does not get longer.
- With reduced motion, and when the file cannot be read, the splash shows
  `assets/branding/splash_logo_still.png`.
- The word STORE is part of the animation and of the still logo.
- The phone draws a plain screen of its own before the first of ours. Its colour
  is written in `android/app/src/main/res/values/colors.xml` and in
  `ios/Runner/Base.lproj/LaunchScreen.storyboard`. **Change `splashGround` and
  you must change both**, or the change of screen is seen as a flash.
- Android 12 and newer would show the app's icon there. `values-v31` and
  `values-night-v31` leave it out, so that only one logo is seen.

Onboarding is four pages in a `PageView` with swipe, Skip, Next and Get
started. Completion is stored by `AppPrefs.setOnboardingComplete()` under
`onboarding_complete_v1`.

The sky, the round background, the logo, the white panel, the dots and the
button stand still. Only the pictures and the words change. A page undoes the
sliding of the pager, and moves its own parts by how far it is from the open
page (`_pager.page`), so they follow the finger and also work with Next:

| Part | Comes in | Gone at |
|---|---|---|
| Person | 150 from the side | 0.8 of a page |
| Words | 28 from the side | 0.45, so two headings are never read together |
| Small things | 14 from below | 0.18, which is about 240 ms after Next |

- Small things float 4 up and 4 down, each in its own time and from its own
  start. Only on the open page, and not while the app is in the background.
- With reduced motion nothing floats or slides: a page is there or it is not.
- `WelcomeLayout` puts everything in its place, from the bottom up: the button,
  the dots, the words, and then the pictures in the room that is left under the
  logo. The round background and the pictures always have one scale, 1.5 at the
  most. The panel is as high as the longest of the four texts needs. When the
  pictures would get too small, the words scroll instead.
- On a screen that is wider than high, the pictures are on the left and the
  panel on the right.
- The heading keeps its two lines. With very large type it grows only as far as
  they fit; the text under it grows all the way.
- The pictures are `assets/illustrations/welcome/*.webp`. They are read at the
  size they are shown: those of page 1 while the splash plays, and those of the
  next page while the one before it is open. One that cannot be read is left out.
- **To change the words**: `onboarding_scenes.dart`.
- **To move a picture or change its float**: `AppWelcome.pages`.
- **To show onboarding again to existing users**: bump the key suffix in
  `AppPrefs` (`onboarding_complete_v2`).
- **To test it locally**: uninstall the app, or clear its app data.

---

## 6. Performance notes

- Decorative loops are driven by one controller per illustration, not one per
  layer, and they pause when the screen is off-stage.
- `AnimatedIllustration`, `SuccessCheck` and `Confetti` each sit in a
  `RepaintBoundary`.
- Staggers are capped at 8 steps (`Motion.delayFor`), so a long grid still
  finishes arriving in ~0.9 s.
- Stagger delay lives **inside the controller's timeline**, never in a
  `Future.delayed` — timers leak into widget tests and can fire after dispose.
- Controllers are created in `initState`, not as `late final` initialisers. A
  widget whose `build` returns early (count 0, reduced motion) would otherwise
  construct its controller *during dispose* and crash.

---

## 7. Why no Rive or Lottie

The brief asked for Rive state machines and Lottie files. Both are binary or
hand-unwritable formats: authoring a genuine `.riv`, or a hand-rolled Lottie
JSON, is not something that can be done honestly here, and shipping placeholder
files that do not animate is worse than not shipping them. Section 12 of the
brief allows exactly this fallback — layered SVG plus `CustomPainter` and native
controllers — and that is what is implemented.

If you later buy or author real Rive assets, the seam is clean:
`AnimatedIllustration` is the only thing that knows how a scene is drawn.
Swap its body for a `RiveAnimation` and every scene and
confirmation picks it up.

---

## 8. Checks

```bash
flutter analyze        # expect the 11 pre-existing style infos, no errors
flutter test
python tool/generate_illustrations.py   # regenerate assets
```

SVG sanity check, worth running after changing the generator:

```bash
python - <<'PY'
import glob, re, xml.dom.minidom as dom
for f in glob.glob("assets/**/*.svg", recursive=True):
    src = open(f, encoding="utf-8").read()
    dom.parseString(src)                       # must be well-formed XML
    for d in re.findall(r'd="([^"]+)"', src):
        assert "--" not in d, (f, d)           # malformed path kills the file
print("ok")
PY
```

`test/screens/splash/splash_screen_test.dart` covers the splash, and
`test/screens/onboarding/onboarding_screen_test.dart` the welcome screens.

---

## 9. Not done yet

Honest list, so nobody goes looking:

- Dark theme: `buildDarkTheme()` exists and `main.dart` passes it as
  `darkTheme`, but `themeMode` is pinned to `ThemeMode.light`. Screens written
  before the design system hard-code `Colors.white`, `IconColors.surface` and
  `IconColors.ink`, so switching to `ThemeMode.system` today gives a
  half-converted app. The switch is a per-screen colour audit, not a theme
  change.
- The success illustrations keep the old green and lime.
- Success animations for the smaller events (account created, phone verified,
  profile updated, seller verified, listing marked sold) are not wired;
  `SuccessPulse` is there for them.
