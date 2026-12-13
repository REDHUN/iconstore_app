import 'package:flutter/material.dart';

/// Central motion vocabulary for the whole app.
///
/// Every animation in iCON picks its duration and curve from here, so motion
/// feels like one system rather than a pile of ad-hoc tweens. The bands follow
/// the brand's motion spec: feedback is near-instant, entrances are unhurried,
/// decorative loops are slow enough to ignore.
class Motion {
  const Motion._();

  // ── Durations ──────────────────────────────────────────────────────────────
  /// Button press / release feedback.
  static const feedback = Duration(milliseconds: 130);

  /// Chips, switches, hearts, badges: anything the finger just touched.
  static const micro = Duration(milliseconds: 200);

  /// Page and route transitions.
  static const screen = Duration(milliseconds: 300);

  /// A card or row arriving in a list.
  ///
  /// 300, not 380: both the iCON design system and the mobile-design guidance
  /// put ordinary transitions at 150–300ms, and this one runs on every card on
  /// the home page at once. With [stagger] capped at eight steps the last card
  /// in a grid now settles around 860ms after the page paints rather than 940.
  static const card = Duration(milliseconds: 300);

  /// A full illustration settling into place.
  static const illustration = Duration(milliseconds: 650);

  /// Confirmation sequences (check draw, confetti, summary reveal).
  static const success = Duration(milliseconds: 1100);

  /// Decorative loops: floating props, drifting sparkles, breathing shapes.
  static const loopSlow = Duration(seconds: 6);
  static const loopMedium = Duration(milliseconds: 4500);
  static const loopFast = Duration(seconds: 3);

  /// Gap between consecutive items in a staggered entrance.
  static const stagger = Duration(milliseconds: 70);

  // ── Curves ─────────────────────────────────────────────────────────────────
  /// The default: things leaving the user's control decelerate.
  static const enter = Curves.easeOutCubic;

  /// Movement that both starts and stops on screen.
  static const move = Curves.easeInOutCubic;

  /// Playful overshoot, used sparingly (hearts, success badges, chips).
  static const pop = Curves.easeOutBack;

  /// Loops that should not have a visible seam.
  static const loop = Curves.easeInOut;

  /// Spring-ish settle for press feedback.
  static const springy = Curves.easeOutQuart;

  /// Staggered entrance delay for the item at [index].
  static Duration delayFor(int index, {Duration step = stagger, int cap = 8}) =>
      step * (index > cap ? cap : index);
}

/// Whether the platform asks for reduced motion (iOS "Reduce Motion", Android
/// "Remove animations"). Decorative loops switch themselves off when true; the
/// illustration still renders, it simply stops moving.
bool reducedMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Scales a duration to zero when the user asked for reduced motion, so an
/// animation becomes an instant state change instead of being skipped entirely.
Duration motionOf(BuildContext context, Duration d) =>
    reducedMotion(context) ? Duration.zero : d;
