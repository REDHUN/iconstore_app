import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'app_cart.dart';
import 'app_colors.dart';
import 'app_market.dart';
import 'app_radius.dart';
import 'app_repair.dart';
import 'app_seller.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The Account page: its measurements. Its colours and most of its words are
/// those of the Seller hub and the Repair pages.
///
/// Drawn for a screen 412 wide.
/// ─────────────────────────────────────────────────────────────────────────────
class AppAccount {
  const AppAccount._();

  // ── The top ────────────────────────────────────────────────────────────────
  /// Over the name of the page. With a Back button the row is higher, and the
  /// name stands where it does without one.
  static const titleTop = 11.0;
  static const titleTopBack = 5.0;
  static const cardTop = AppSpacing.s16;

  /// The Back button stands as far from the edge as on the other pages, a little
  /// outside the margin of this one.
  static const backOut =
      AppSpacing.page -
      AppRepair.backSide +
      (AppSize.minTap - AppRepair.back) / 2;
  static TextStyle title(AppTextStyles t, Color on) =>
      AppMarket.title(t).copyWith(color: on);

  /// How far a dark ground goes behind the first card.
  static const darkUnder = 44.0;

  /// The scroll over which the clock gets the page behind it.
  static const clockFade = 44.0;

  // ── Who it is ──────────────────────────────────────────────────────────────
  static const profileR = AppRadius.heroR;
  static const profilePad = EdgeInsets.fromLTRB(16, 16, 14, 16);
  static const avatar = 56.0;
  static const avatarIcon = 26.0;
  static const profileGap = 14.0;
  static const editGap = AppSpacing.s8;

  /// Between the row and large words, which stand under it.
  static const wordsTop = AppSpacing.s12;

  /// How much smaller a long name may get before it goes there as well.
  static const nameLeast = 0.8;
  static const edit = 44.0;
  static const editIcon = AppSize.icon;
  static Color editGround(AppColors c) => MarketColors.of(c).mapCardView;
  static TextStyle letter(AppTextStyles t, Color on) =>
      AppSeller.letter(t, on).copyWith(fontSize: 21);
  static TextStyle name(AppTextStyles t) => AppSeller.name(t, AppMarket.ink(t));
  static TextStyle number(AppTextStyles t) => AppMarket.hint(t);

  // ── Not logged in ──────────────────────────────────────────────────────────
  static const welcomePad = AppSpacing.s20;
  static const welcomeTextTop = 5.0;
  static TextStyle welcome(AppTextStyles t) => t.sectionSmall.copyWith(
    fontSize: 23,
    height: 29 / 23,
    letterSpacing: -0.5,
    color: AppMarket.ink(t),
  );
  static TextStyle welcomeText(AppTextStyles t) => AppRepair.hint(t);

  /// The sentence stands in two lines beside the boy.
  static const welcomeWords = 172.0;
  static const button = AppCart.emptyButton;
  static const buttonR = AppRepair.barButtonR;

  static const boy = 'assets/illustrations/welcome/welcome_1.webp';

  /// From the top of the card to the button, over whose edge the boy looks.
  static const welcomeTop = 138.0;

  /// Where he and the light behind him are, from the right edge of the card and
  /// from its top.
  static const boySize = Size(232, 268);
  static const boyRight = -36.0;
  static const boyTop = 6.0;
  static const light = 150.0;
  static const lightRight = -6.0;
  static const lightTop = 12.0;

  /// How much of the width of the card he takes, and the smallest he may get
  /// before he goes.
  static const boyRoom = 154.0;
  static const boyGap = AppSpacing.s8;
  static const boyLeast = 0.6;

  static double boyScale(double free) {
    final scale = (free - boyGap) / boyRoom;
    return scale < boyLeast ? 0 : math.min(1, scale);
  }

  /// Between the words and the button when he is not there.
  static const buttonTop = AppSpacing.s16;

  // ── The headings ───────────────────────────────────────────────────────────
  static const sectionTop = 26.0;
  static const sectionGap = AppSpacing.s12;
  static TextStyle section(AppTextStyles t) => AppSeller.section(t);

  // ── Your activity ──────────────────────────────────────────────────────────
  static const _welcome = 'assets/illustrations/welcome';
  static const _props = 'assets/illustrations/props';

  static const gap = 10.0;
  static const tileR = AppMarket.cardR;
  static const half = 124.0;

  /// Less at the right, so that "My marketplace" stays on one line at 360 wide.
  static const halfNamePad = EdgeInsets.fromLTRB(16, 16, 12, 16);

  /// The files have clear room round what is on them, so a picture is larger
  /// than it looks and reaches to the edge of its tile.
  static const AccountPicture orders = (
    asset: '$_welcome/item_parcel.webp',
    height: 74,
    right: 11,
    bottom: 9,
    small: 60,
  );
  static const AccountPicture ads = (
    asset: '$_welcome/item_tag.webp',
    height: 102,
    right: -3,
    bottom: -2,
    small: 72,
  );
  static const AccountPicture saved = (
    asset: '$_props/item_heart.webp',
    height: 54,
    right: 0,
    bottom: 0,
    small: 54,
  );
  static const AccountPicture sell = (
    asset: '$_props/item_coin.webp',
    height: 54,
    right: 0,
    bottom: 0,
    small: 54,
  );
  static const AccountPicture repairs = (
    asset: '$_welcome/item_wrench.webp',
    height: 72,
    right: 0,
    bottom: 0,
    small: 72,
  );
  static TextStyle halfName(AppTextStyles t) =>
      AppRepair.pricedName(t).copyWith(height: 21 / 16);

  /// Up to this text size and this many lines the name and the picture share the
  /// lower half of a tile. Beyond it the picture stands under the name.
  static const halfScale = 1.15;
  static const halfLines = 2;

  static const third = 112.0;
  static const thirdTop = 14.0;
  static const thirdPicture = 54.0;
  static const thirdNameTop = AppSpacing.s8;
  static const thirdFoot = 18.0;
  static const thirdSide = AppSpacing.s4;
  static TextStyle thirdName(AppTextStyles t) => t.label.copyWith(
    height: 18 / 14,
    letterSpacing: 0,
    color: AppMarket.ink(t),
  );

  /// A tile over the whole width, for large words.
  static const wide = 84.0;
  static const widePad = EdgeInsets.fromLTRB(16, 12, 16, 12);
  static const widePicture = Size(72, 60);

  // ── More ───────────────────────────────────────────────────────────────────
  static const row = 60.0;
  static const rowPad = EdgeInsets.fromLTRB(14, 10, 18, 10);
  static const rowTile = 38.0;
  static const rowTileR = AppRadius.smallR;
  static const rowIcon = 19.0;
  static const rowGap = 14.0;
  static const rowEnd = AppSpacing.s12;
  static const arrow = AppSize.iconTab;
  static TextStyle rowName(AppTextStyles t) =>
      t.bodyStrong.copyWith(height: 20 / 15, color: AppMarket.ink(t));
  static TextStyle rowValue(AppTextStyles t) => AppMarket.hint(t);

  // ── Log out, and the last line ─────────────────────────────────────────────
  static const outTop = 14.0;
  static const out = 56.0;
  static const outIcon = AppSize.icon;
  static const outGap = 10.0;
  static TextStyle outWords(AppTextStyles t, Color on) =>
      t.buttonSmall.copyWith(letterSpacing: 0, color: on);
  static const lastTop = AppSpacing.s20;
  static const pageFoot = AppSpacing.s24;
  static TextStyle last(AppTextStyles t) => AppMarket.spec(t);
}

/// A picture on a tile: how high it is there and where, and how high beside the
/// name on a wide tile.
typedef AccountPicture = ({
  String asset,
  double height,
  double right,
  double bottom,
  double small,
});
