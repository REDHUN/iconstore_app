import 'package:flutter/widgets.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The motion vocabulary. Every animation picks its duration and curve here, so
/// the app moves like one system rather than a pile of ad-hoc tweens.
///
/// Feedback is near-instant, entrances are unhurried, decorative loops are slow
/// enough to ignore. When the platform asks for reduced motion every duration
/// below collapses to zero and every loop stops on its final frame — route a
/// duration through [of] and a loop through [loopsEnabled] and that happens for
/// free.
/// ─────────────────────────────────────────────────────────────────────────────
class AppMotion {
  const AppMotion._();

  /// The brand curve: things leaving the finger decelerate hard and settle.
  /// `cubic(0.2, 0, 0, 1)`.
  static const curve = Cubic(0.2, 0, 0, 1);

  /// Movement that both starts and stops on screen.
  static const curveMove = Curves.easeInOutCubic;

  /// Playful overshoot, used sparingly: hearts, success badges.
  static const curvePop = Curves.easeOutBack;

  /// Loops that must not show a seam.
  static const curveLoop = Curves.easeInOut;

  /// A heart filling and popping 1 → 1.25 → 1.
  static const micro = Duration(milliseconds: 220);

  /// The sliding segment pill, the tab indicator, a chip selecting.
  static const standard = Duration(milliseconds: 280);

  /// Press feedback: a card, tile, chip or button scaling to 0.97.
  static const press = Duration(milliseconds: 160);

  /// The scale a pressed surface shrinks to.
  static const pressScale = 0.97;

  static const sheetIn = Duration(milliseconds: 320);
  static const sheetOut = Duration(milliseconds: 240);

  /// A home section rising 18 px and fading in.
  static const enter = Duration(milliseconds: 620);

  /// How far a section rises as it enters.
  static const enterOffset = 18.0;

  /// The gap between consecutive items in a staggered entrance.
  static const stagger = Duration(milliseconds: 70);

  /// Decorative loops: a banner's slow zoom, the Flash Sale glint, Pixel
  /// floating, the onboarding illustration drifting.
  static const ambientFast = Duration(seconds: 3);
  static const ambientMedium = Duration(milliseconds: 4500);
  static const ambientSlow = Duration(seconds: 8);

  /// The float an ambient loop travels, in logical pixels.
  static const floatOffset = 6.0;

  /// How long a campaign banner holds before the carousel advances, and so
  /// how long the active dot takes to fill.
  static const bannerHold = Duration(seconds: 5);

  /// The masthead taking the colour of the next hero picture. Slower than the
  /// card, so the light follows the phone rather than switching with it.
  static const heroFade = Duration(milliseconds: 900);

  /// How long a toast stays. Long enough to read "Saved to Wishlist · View"
  /// and reach the action, short enough not to sit over the next tap.
  static const toast = Duration(seconds: 4);

  /// A route transition.
  static const screen = Duration(milliseconds: 300);

  /// The staggered delay for the item at [index], capped so the last card in a
  /// long grid still settles promptly.
  static Duration delayFor(int index, {Duration step = stagger, int cap = 8}) =>
      step * (index > cap ? cap : index);

  /// Whether the platform asks for reduced motion (iOS "Reduce Motion",
  /// Android "Remove animations").
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// Scales a duration to zero under reduced motion, turning an animation into
  /// an instant state change rather than skipping it.
  static Duration of(BuildContext context, Duration d) =>
      reduced(context) ? Duration.zero : d;

  /// Whether decorative loops may run. False under reduced motion, where a
  /// loop holds its final frame instead.
  static bool loopsEnabled(BuildContext context) => !reduced(context);
}
