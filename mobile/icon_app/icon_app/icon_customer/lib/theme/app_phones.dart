import 'package:flutter/widgets.dart';

import 'app_cart.dart';
import 'app_colors.dart';
import 'app_market.dart';
import 'app_radius.dart';
import 'app_repair.dart';
import 'app_seller.dart';
import 'app_spacing.dart';
import 'app_theme_colors.dart';
import 'app_typography.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The page that lists the phones of the shop: its measurements, and what it does
/// not share with the Repair pages, whose top and sheet it wears.
///
/// Drawn for a screen 412 wide.
/// ─────────────────────────────────────────────────────────────────────────────
class AppPhones {
  const AppPhones._();

  // ── Colour ─────────────────────────────────────────────────────────────────
  static const _own = AppThemeColors.own;

  /// Behind the photo of a phone.
  static LinearGradient panel(AppColors c) {
    if (c.actionPrimary != _own.actionPrimary ||
        c.pageGround != _own.pageGround) {
      return AppCart.photoGround(c);
    }
    final market = MarketColors.of(c);
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [market.pinPhotoGround, market.ground],
    );
  }

  /// A choice in a sheet, and the quiet button beside the dark one.
  static Color pale(AppColors c) => MarketColors.of(c).mapCardView;

  /// A saving, and the budget that is on: a light orange and the words on it.
  static Color warm(AppColors c) => AppSeller.renew(c);
  static Color warmWords(AppColors c) => AppSeller.renewWords(c);

  // ── The top ────────────────────────────────────────────────────────────────
  static const backGap = AppSpacing.s8;
  static const bagGap = 6.0;
  static const bagSide = AppRepair.backSide - 2;
  static const search = AppSize.iconCircle;
  static const searchR = BorderRadius.all(Radius.circular(search / 2));
  static const searchStart = 13.0;
  static const searchGap = AppSpacing.s8;
  static const searchEnd = AppSpacing.s8;
  static const filters = AppSize.minTap;

  /// Its hint gets this much smaller before it gets shorter.
  static const hintLeast = 0.9;

  /// The mark on the filters while one is on, from the middle of the icon.
  static const mark = 9.0;
  static const markAt = Offset(10, -9);

  static const titleTop = AppSpacing.s12;
  static const titleSide = AppSpacing.page;

  /// The same row on the page itself, where the top has no room for it.
  static const titleTopPage = AppSpacing.s16;
  static const titleFootPage = AppSpacing.s4;
  static const titleFoot = AppSpacing.s12;
  static const barFoot = AppSpacing.s12;
  static const sort = AppSize.minTap;
  static const sortIcon = AppSize.iconTab;
  static const sortIconGap = AppSpacing.s8;
  static const sortGap = AppSpacing.s16;
  static TextStyle title(AppTextStyles t, Color on) => t.title.copyWith(
    fontSize: 26,
    height: 31 / 26,
    letterSpacing: -0.6,
    color: on,
  );
  static TextStyle count(AppTextStyles t, Color on) =>
      t.bodySmall.copyWith(height: 19 / 14, color: on);
  static TextStyle sortWords(AppTextStyles t, Color on) =>
      t.label.copyWith(letterSpacing: 0, color: on);

  // ── The brands ─────────────────────────────────────────────────────────────
  static const pageTop = 18.0;
  static const brand = Size(84, 80);
  static const brandR = AppRadius.panelR;
  static const brandGap = 10.0;
  static const brandTop = 1.0;
  static const brandBox = 50.0;
  static const brandSide = AppSpacing.s8;

  /// A longer name makes its card wider, up to this.
  static const brandMost = 190.0;
  static const brandLine = 2.0;

  /// A logo covers this much, in square points.
  static const brandLogo = 760.0;
  static const brandLogoMost = Size(52, 34);
  static const brandGrid = AppSize.iconLg;
  static const brandsWaiting = 5;
  static TextStyle brandName(AppTextStyles t, {bool chosen = false}) =>
      AppRepair.brand(
        t,
      ).copyWith(fontWeight: chosen ? FontWeight.w600 : FontWeight.w400);

  // ── The budget that is on ──────────────────────────────────────────────────
  static const pill = AppSize.chip;
  static const pillTop = AppSpacing.s12;
  static const pillFoot = 10.0;
  static const pillStart = AppSpacing.s16;
  static const pillEnd = 14.0;
  static const pillGap = AppSpacing.s8;
  static const pillCross = AppSize.iconSm;

  // ── A phone ────────────────────────────────────────────────────────────────
  static const gridTop = AppSpacing.s16;
  static const gap = AppSpacing.grid;
  static const cardR = AppRadius.heroR;
  static const cardPad = AppSpacing.s8;
  static const photoHeight = 158.0;
  static const panelR = AppRadius.cardR;
  static const photo = Size(142, 134);
  static const photoSide = AppSpacing.s8;
  static const tagAt = AppSpacing.s8;
  static const tagPad = EdgeInsets.symmetric(horizontal: 9, vertical: 3);

  /// Beside the words, on top of [cardPad].
  static const wordsSide = 6.0;
  static const wordsTop = AppSpacing.s12;
  static const kindTop = 5.0;
  static const priceTop = 7.0;
  static const wasTop = 1.0;
  static const cardFoot = 14.0;
  static const nameLeast = 0.8;

  /// How many lines a name may take. Large words need more of them.
  static int nameLines(double scale) => AppMarket.nameLines(scale);

  static TextStyle kind(AppTextStyles t) =>
      AppMarket.distance(t).copyWith(letterSpacing: 0);
  static TextStyle name(AppTextStyles t) => t.productName.copyWith(
    fontWeight: FontWeight.w600,
    color: AppMarket.ink(t),
  );
  static TextStyle price(AppTextStyles t) => AppMarket.price(t);
  static TextStyle from(AppTextStyles t) => AppMarket.distance(t);
  static const fromGap = AppSpacing.s4;
  static TextStyle was(AppTextStyles t) => t.priceWas;
  static const wasGap = AppSpacing.s8;
  static TextStyle notify(AppTextStyles t) =>
      t.buttonSmall.copyWith(color: AppMarket.quiet(t));
  static const notifyGap = 6.0;
  static TextStyle tag(AppTextStyles t, Color on) =>
      AppMarket.place(t).copyWith(fontSize: 12, height: 16 / 12, color: on);

  static const dot = 13.0;
  static const dotGap = AppSpacing.s4;
  static const dots = 4;

  /// Between the condition and the dots, at the least.
  static const dotsGap = AppSpacing.s8;

  /// How wide [count] dots are.
  static double dotsWidth(int count) =>
      count == 0 ? 0 : count * dot + (count - 1) * dotGap;

  static const roomy = 1.6;

  /// Two side by side, more on a wide screen, and half as many for large text.
  static int columns(double width, double scale) =>
      (width >= 700 ? 4 : 2) ~/ (scale > roomy - 0.01 ? 2 : 1);

  /// How many grey cards there are at first, and the lines on them.
  static const waiting = 6;
  static const barName = 14.0;
  static const barKind = 11.0;
  static const barPrice = 17.0;
  static const pageFoot = AppRepair.pageFoot;

  // ── Nothing to show ────────────────────────────────────────────────────────
  static const empty = 'assets/illustrations/welcome/item_phone.webp';
  static const emptyHeight = 150.0;
  static const emptyTop = AppSpacing.s20;

  // ── The two sheets ─────────────────────────────────────────────────────────
  static const sheetR = AppMarket.sheetR;
  static const sheetHead = EdgeInsets.fromLTRB(20, 13, 20, 0);
  static const sheetFoot = AppSpacing.s20;

  static const choicesTop = 7.0;
  static const choiceSide = 10.0;
  static const choice = 56.0;
  static const choiceR = AppRadius.buttonR;
  static const choicePad = EdgeInsets.symmetric(horizontal: 10, vertical: 8);
  static const choiceGap = 14.0;
  static TextStyle choiceWords(AppTextStyles t, {required bool chosen}) =>
      t.button.copyWith(
        height: 22 / 16,
        letterSpacing: 0,
        fontWeight: chosen ? FontWeight.w600 : FontWeight.w400,
        color: AppMarket.ink(t),
      );

  static const groupTop = 11.0;
  static TextStyle group(AppTextStyles t) => t.buttonSmall.copyWith(
    height: 20 / 15,
    letterSpacing: 0,
    color: AppMarket.ink(t),
  );
  static const budgetsTop = AppSpacing.s12;
  static const budget = 54.0;
  static const budgetR = AppRadius.cardR;
  static const budgetGap = 10.0;
  static const budgetPad = EdgeInsets.symmetric(horizontal: 6, vertical: 8);
  static TextStyle budgetWords(AppTextStyles t, Color on) =>
      t.buttonSmall.copyWith(height: 20 / 15, letterSpacing: 0, color: on);

  static const buttonsTop = 22.0;
  static const button = 56.0;
  static const buttonR = AppRepair.barButtonR;
  static const buttonGap = 10.0;
  static const clear = 112.0;

  /// The words over which the two buttons stand under each other.
  static const buttonsScale = AppRepair.roomyScale;
}
