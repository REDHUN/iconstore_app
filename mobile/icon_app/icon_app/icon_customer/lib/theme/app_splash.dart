import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'app_palette.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The splash: its colours, its measurements and its clock.
///
/// Drawn for a screen 412 wide and 915 high. The phone shows a plain screen of
/// its own before the first of ours, and that one must be [ground] too, or the
/// change is seen: `launch_background` on Android, `LaunchScreen.storyboard` on
/// iPhone.
/// ─────────────────────────────────────────────────────────────────────────────
class AppSplash {
  const AppSplash._();

  static const ground = AppPalette.splashGround;

  // ── Time ───────────────────────────────────────────────────────────────────
  /// How long the logo takes, which is also how long the splash lasts when the
  /// app is ready: 108 frames, 60 to the second.
  static const play = Duration(milliseconds: 1800);

  static const skyFade = Duration(milliseconds: 300);

  /// When the words begin to show, and how long that takes.
  static const wordsFrom = Duration(milliseconds: 1450);
  static const wordsFade = Duration(milliseconds: 400);

  // ── Size ───────────────────────────────────────────────────────────────────
  static const _width = 412.0;
  static const _sky = 310.0;
  static const _logo = Size(360, 240);
  static const _logoMost = 420.0;

  /// How far the middle of the logo is above the middle of the screen.
  static const _logoLift = 12.0;

  /// A screen less than this many times as high as it is wide is a low one: a
  /// phone on its side, half a screen, a tablet. The sky takes no more than
  /// this part of it.
  static const _low = 2.0;
  static const _lowSky = 1 / 3;

  /// From the bottom of the screen, above the phone's own buttons.
  static const wordsFoot = 56.0;
  static const _lineFoot = 100.0;

  /// The line shown when the app takes long to start.
  static const line = Size(104, 3);
  static const lineTrack = AppPalette.splashTrack;
  static const lineMark = AppPalette.splashMark;

  /// What the line shows of itself when nothing may move.
  static const lineStill = 0.35;

  static TextStyle words(AppTextStyles text) => text.label.copyWith(
    fontWeight: FontWeight.w500,
    letterSpacing: 0.28,
    color: AppPalette.headerText,
  );

  /// How high the sky is on a screen of this [size].
  static double skyHeight(Size size) {
    final drawn = size.width * _sky / _width;
    if (size.height >= size.width * _low) return drawn;
    return math.min(drawn, size.height * _lowSky);
  }

  /// How far the line is from the bottom. With very large type the words grow
  /// up to it, and it makes room.
  static double lineFoot(double wordsHeight) =>
      math.max(_lineFoot, wordsFoot + wordsHeight + AppSpacing.s8);

  /// Where the logo is on a screen of this [size], [foot] of which is taken from
  /// the bottom up by the line and what is under it.
  ///
  /// It is only moved, and then made smaller, where the sky and the line leave
  /// too little room between them.
  static Rect logo(Size size, {required double foot}) {
    final top = skyHeight(size);
    final room = math.max(0.0, size.height - foot - top);
    final width = [
      size.shortestSide * _logo.width / _width,
      _logoMost,
      room * _logo.aspectRatio,
    ].reduce(math.min);
    final height = width / _logo.aspectRatio;
    final double middle = clampDouble(
      size.height / 2 - _logoLift,
      top + height / 2,
      math.max(top + height / 2, size.height - foot - height / 2),
    );
    return Rect.fromCenter(
      center: Offset(size.width / 2, middle),
      width: width,
      height: height,
    );
  }
}
