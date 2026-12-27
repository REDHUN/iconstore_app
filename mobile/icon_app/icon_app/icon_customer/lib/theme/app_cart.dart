import 'package:flutter/widgets.dart';

import 'app_colors.dart';
import 'app_market.dart';
import 'app_palette.dart';
import 'app_radius.dart';
import 'app_repair.dart';
import 'app_spacing.dart';
import 'app_theme_colors.dart';
import 'app_typography.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The cart: its measurements, and what it does not share with the Repair pages,
/// whose top, sheet, cards and bar it wears.
///
/// Drawn for a screen 412 wide and 915 high.
/// ─────────────────────────────────────────────────────────────────────────────
class AppCart {
  const AppCart._();

  // ── Colour ─────────────────────────────────────────────────────────────────
  static const _own = AppThemeColors.own;

  static bool _tints(AppColors c) =>
      c.actionPrimary == _own.actionPrimary && c.pageGround == _own.pageGround;

  /// Behind the photo of a phone.
  static LinearGradient photoGround(AppColors c) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: _tints(c)
        ? const [AppPalette.cartPhotoTop, AppPalette.loginDigit]
        : [c.surfaceSelected, Color.lerp(c.surface, c.surfaceSelected, 0.4)!],
  );

  /// Behind the quantity, and the drawing on it that cannot be pressed.
  static Color stepper(AppColors c) => MarketColors.of(c).mapCardView;
  static Color stepOff(AppColors c) =>
      MarketColors.of(c).mark.withValues(alpha: 0.32);

  // ── The page ───────────────────────────────────────────────────────────────
  static const pageTop = AppSpacing.s20;
  static const pageFoot = AppSpacing.s24;
  static const gap = 14.0;
  static const cardR = AppRadius.heroR;

  // ── A phone ────────────────────────────────────────────────────────────────
  static const linePad = AppSpacing.s12;
  static const tile = Size(116, 150);
  static const tileR = AppRadius.cardR;
  static const photo = 114.0;

  /// For large words, which need the room more than the photo does.
  static const tileSmall = Size(92, 119);
  static const photoSmall = 90.0;
  static const wordsGap = AppSpacing.s16;
  static const wordsTop = AppSpacing.s4;
  static const kindTop = 1.0;
  static const priceTop = AppSpacing.s8;
  static const eachGap = AppSpacing.s8;

  /// Puts it on the line of the price, which is larger.
  static const eachFoot = 2.0;
  static const footGap = AppSpacing.s8;

  static TextStyle name(AppTextStyles t) => AppRepair.deviceName(t);

  /// Two lines at most. With larger words as many as it takes, so that nobody
  /// who needs them gets less of the name.
  static int? nameLines(double scale) => scale > 1 ? null : 2;
  static TextStyle kind(AppTextStyles t) => AppMarket.hint(t);
  static TextStyle price(AppTextStyles t) => t.price.copyWith(
    fontSize: 21,
    height: 26 / 21,
    fontWeight: FontWeight.w600,
    color: AppMarket.ink(t),
  );
  static TextStyle small(AppTextStyles t) => AppMarket.spec(t);

  static const step = 44.0;
  static const stepIcon = AppSize.icon;
  static const stepNumber = 22.0;
  static const bin = AppSize.icon;
  static TextStyle number(AppTextStyles t) =>
      t.button.copyWith(letterSpacing: 0, color: AppMarket.ink(t));

  /// The bin is drawn in the middle of its 48, which so reaches a little into the
  /// margin of the card.
  static const binOut = 2.0;

  /// What the quantity and the bin need side by side.
  static const footLeast = step * 2 + stepNumber + AppSize.minTap;

  // ── The exchange ───────────────────────────────────────────────────────────
  static const exchange = 150.0;
  static const exchangePad = 14.0;
  static const exchangeTile = 48.0;
  static const exchangeTileR = BorderRadius.all(Radius.circular(16));
  static const exchangeIcon = AppSize.icon;
  static const exchangeGap = AppSpacing.s12;
  static const exchangeLineTop = 2.0;
  static const exchangeClose = 44.0;
  static const exchangeCloseAt = AppSpacing.s8;

  /// "Change" and what can be tapped round it.
  static const exchangeChange = 42.0;
  static const exchangeChangeTop = AppSpacing.s8;
  static TextStyle exchangeWords(AppTextStyles t) => AppMarket.distance(t);
  static TextStyle exchangeName(AppTextStyles t) => AppRepair.chosenName(t);
  static TextStyle exchangeChangeWords(AppTextStyles t, Color on) =>
      AppRepair.changeWords(t, on);

  // ── The price list ─────────────────────────────────────────────────────────
  static const listPad = EdgeInsets.symmetric(horizontal: 20, vertical: 18);
  static const listGap = 10.0;
  static const ruleGap = 14.0;
  static TextStyle listLabel(AppTextStyles t) =>
      t.body.copyWith(color: AppMarket.quiet(t));
  static TextStyle listValue(AppTextStyles t) =>
      t.body.copyWith(color: AppMarket.ink(t));
  static TextStyle listCredit(AppTextStyles t, Color on) =>
      t.body.copyWith(fontWeight: FontWeight.w600, color: on);
  static TextStyle listTotal(AppTextStyles t) => AppRepair.subheading(t);

  /// The sentence under it stands a little in from the cards.
  static const taxesSide = AppSpacing.s4;

  // ── The bar at the foot ────────────────────────────────────────────────────
  static const barButton = 208.0;
  static TextStyle barTotal(AppTextStyles t) =>
      AppRepair.barTotal(t).copyWith(fontSize: 22, height: 28 / 22);

  // ── The empty cart ─────────────────────────────────────────────────────────
  static const bag = 'assets/illustrations/welcome/item_bag.webp';
  static const bagHeight = 168.0;
  static const light = 216.0;
  static const emptyPad = EdgeInsets.symmetric(horizontal: 32, vertical: 16);

  /// It stands above the middle: less than a quarter of what is free is over
  /// it.
  static const emptyAt = Alignment(0, -0.56);
  static const emptyTitleTop = 28.0;
  static const emptyTextTop = AppSpacing.s8;
  static const emptyButtonTop = 28.0;
  static const emptyButton = 56.0;
  static TextStyle emptyTitle(AppTextStyles t) => AppRepair.heading(t);
  static TextStyle emptyText(AppTextStyles t) =>
      t.body.copyWith(fontSize: 16, height: 24 / 16, color: AppMarket.quiet(t));
}
