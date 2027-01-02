import 'package:flutter/widgets.dart';

import 'app_colors.dart';
import 'app_market.dart';
import 'app_motion.dart';
import 'app_seller.dart';
import 'app_spacing.dart';
import 'app_theme_colors.dart';
import 'app_typography.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The small messages at the foot of the page: their measurements, and how long
/// they stay.
///
/// Drawn for a screen 412 wide.
/// ─────────────────────────────────────────────────────────────────────────────
class AppMessage {
  const AppMessage._();

  // ── How long ───────────────────────────────────────────────────────────────
  // None of these goes through [AppMotion.of]: with animations off there is as
  // much to read as before.
  static const stays = AppMotion.toast;
  static const undoStays = Duration(seconds: 5);
  static const viewStays = Duration(seconds: 8);

  // ── The card ───────────────────────────────────────────────────────────────
  static const margin = EdgeInsets.fromLTRB(12, 0, 12, 12);
  static const mostWide = 480.0;
  static const radius = 22.0;
  static const cardR = BorderRadius.all(Radius.circular(radius));
  static const pad = 12.0;
  static const least = 68.0;

  /// How much of the free height it takes at most. A longer text scrolls.
  static const mostShare = 0.6;

  /// On a phone on its side the bar of the page may take half of the screen, in
  /// large text. There is less for the card then, and its words grow less: they
  /// are all there at once sooner than larger ones that have to be scrolled.
  static bool isShort(double height) => height < AppMarket.mapShort;
  static const mostShareShort = 0.38;
  static const mostTextShort = 1.4;

  /// How far it rises as it comes in.
  static const rise = 20.0;
  static List<BoxShadow> shadow(AppTextStyles t) => [
    BoxShadow(
      color: AppMarket.ink(t).withValues(alpha: 0.24),
      blurRadius: 40,
      offset: const Offset(0, 16),
    ),
    BoxShadow(
      color: AppMarket.ink(t).withValues(alpha: 0.08),
      blurRadius: 2,
      offset: const Offset(0, 1),
    ),
  ];

  // ── The tile ───────────────────────────────────────────────────────────────
  static const tile = 44.0;
  static const tileR = BorderRadius.all(Radius.circular(15));
  static const icon = 22.0;

  // ── The words ──────────────────────────────────────────────────────────────
  static const gap = 12.0;
  static const titleGap = 1.0;
  static const newsLines = 3;
  static TextStyle title(AppTextStyles t) =>
      t.buttonSmall.copyWith(color: AppMarket.ink(t));
  static TextStyle text(AppTextStyles t) =>
      t.bodySmall.copyWith(height: 19 / 14, color: AppMarket.quiet(t));
  static TextStyle alone(AppTextStyles t) =>
      t.bodyStrong.copyWith(height: 20 / 15, color: AppMarket.ink(t));

  // ── The button ─────────────────────────────────────────────────────────────
  static const button = AppSize.minTapText;
  static const buttonLeast = 64.0;
  static const buttonPad = EdgeInsets.symmetric(horizontal: 16, vertical: 8);
  static const buttonR = tileR;
  static const buttonUnder = 10.0;
  static Color buttonGround(AppColors c) => AppSeller.renew(c);
  static TextStyle buttonWords(AppTextStyles t, AppColors c) =>
      t.buttonSmall.copyWith(color: AppSeller.renewWords(c));

  /// How wide "Undo" is, the longer of the two, and the least room the words
  /// need beside it. With less, as with large text, it goes under them.
  static const _undo = 39.0;
  static const _wordsLeast = 116.0;
  static bool buttonBeside(double width, TextScaler scaler) =>
      width - tile - gap * 2 - buttonPad.horizontal - scaler.scale(_undo) >=
      scaler.scale(_wordsLeast);

  // ── The time that is left for "Undo" ───────────────────────────────────────
  static const line = 4.0;
  static const lineR = BorderRadius.all(Radius.circular(2));
  static const lineSide = 14.0;
  static const lineFoot = 9.0;

  /// How much higher it makes the card.
  static const lineRoom = 12.0;
  static Color lineGround(AppColors c) => MarketColors.of(c).rule;
  static Color lineColor(AppColors c) => c.accent == AppThemeColors.own.accent
      ? MarketColors.of(c).saved
      : c.markOn(lineGround(c));
}
