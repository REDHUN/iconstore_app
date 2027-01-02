import 'package:flutter/widgets.dart';

import 'app_colors.dart';
import 'app_login.dart';
import 'app_market.dart';
import 'app_palette.dart';
import 'app_radius.dart';
import 'app_repair.dart';
import 'app_sell.dart';
import 'app_seller.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The three steps in which a seller writes an ad: their measurements, and what
/// they do not share with the pages that sell a phone to the shop, whose top,
/// fields and cards they have.
///
/// Drawn for a screen 412 wide.
/// ─────────────────────────────────────────────────────────────────────────────
class AppNewAd {
  const AppNewAd._();

  // ── What they share ────────────────────────────────────────────────────────
  static const steps = 3;

  /// Three boxes or words side by side, and twice as many on a wide screen.
  static const wide = 700.0;
  static const gap = 10.0;
  static const wrongTop = AppSpacing.s8;
  static TextStyle wrong(AppTextStyles t, Color on) =>
      AppSell.fieldWrong(t, on);

  /// Where on the page a part comes to stand that has something missing.
  static const showAt = 0.6;

  // A card or a row with a tile, a name and a line under it.
  static const rowPad = EdgeInsets.fromLTRB(9, 8, 16, 8);
  static const rowGap = 14.0;
  static const rowEnd = AppSpacing.s8;
  static const rowArrow = AppSize.icon;
  static TextStyle rowName(AppTextStyles t) => AppRepair.pricedName(t);
  static TextStyle rowLine(AppTextStyles t) => AppRepair.hint(t);
  static LinearGradient tileGround(AppColors c) => AppSell.photoGround(c);
  static Color tileMark(AppColors c) => AppSeller.mark(c);

  // ── The photos ─────────────────────────────────────────────────────────────
  static const photo = 94.0;
  static const photoRadius = AppRadius.panel;
  static const photoR = AppRadius.panelR;
  static const photoIcon = AppSize.iconLg;
  static const photoWordsTop = 6.0;
  static const photoSide = AppSpacing.s8;
  static const photoPlus = AppSize.iconLg;
  static Color photoEmpty(AppColors c) => AppSell.pale(c);
  static Color photoDash(AppColors c) =>
      Color.lerp(AppSell.pale(c), AppLogin.mark(c), 0.32)!;
  static TextStyle photoWords(AppTextStyles t, Color on) =>
      AppRepair.changeWords(t, on);

  static const cover = 24.0;
  static const coverAt = AppSpacing.s8;
  static const coverPad = EdgeInsets.symmetric(horizontal: 9);
  static TextStyle coverWords(AppTextStyles t, Color on) =>
      AppMarket.condition(t).copyWith(color: on);

  static const cross = 26.0;
  static const crossAt = 3.0;
  static const crossTap = AppSize.minTapText;
  static const crossIcon = 14.0;

  // ── The phone ──────────────────────────────────────────────────────────────
  static const model = 76.0;
  static const modelTile = Size(56, 60);
  static const modelTileR = BorderRadius.all(Radius.circular(16));
  static const modelPhoto = EdgeInsets.all(6);
  static const modelPlateR = AppRadius.smallR;
  static const modelIcon = AppSize.iconLg;

  static const sizesTop = AppSpacing.s8;
  static const sizesRow = AppSize.minTap;
  static const sizesFoot = 14.0;
  static TextStyle sizesName(AppTextStyles t) => AppSell.howName(t);
  static TextStyle sizesOther(AppTextStyles t, Color on) =>
      AppRepair.changeWords(t, on);

  static const pick = AppSize.minTap;
  static const pickR = AppRadius.buttonR;
  static const pickSide = 5.0;
  static TextStyle pickWords(AppTextStyles t, Color on) =>
      AppRepair.changeWords(t, on);

  /// A long title is seen whole.
  static const titleLines = 6;

  // ── The condition ──────────────────────────────────────────────────────────
  static const condition = 68.0;
  static const conditionsPad = EdgeInsets.all(6);
  static const conditionPad = EdgeInsets.symmetric(
    horizontal: 12,
    vertical: 10,
  );
  static const conditionR = BorderRadius.all(Radius.circular(17));
  static const conditionGap = AppSell.radioGap;

  static const extrasTop = 18.0;
  static const extra = 104.0;
  static const extraPad = EdgeInsets.fromLTRB(14, 14, 12, 12);
  static const extraWordsTop = AppSpacing.s8;
  static const extraTile = 36.0;
  static const extraTileR = BorderRadius.all(Radius.circular(12));
  static const extraIcon = AppSize.icon;
  static const extraMark = 24.0;
  static const extraMarkR = BorderRadius.all(Radius.circular(8));
  static const extraMarkIcon = AppSize.iconSm;
  static TextStyle extraWords(AppTextStyles t) =>
      AppRepair.changeWords(t, AppMarket.ink(t));

  // ── The price and the contact ──────────────────────────────────────────────
  static const price = 72.0;
  static const priceR = AppMarket.cardR;
  static TextStyle amount(AppTextStyles t) =>
      AppMarket.price(t).copyWith(fontSize: 30, height: 38 / 30);

  static const description = 104.0;
  static const descriptionR = AppRadius.cardR;
  static const descriptionPad = EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 14,
  );
  static const descriptionLeast = 3;
  static const descriptionLines = 6;

  static const place = 68.0;
  static const placePad = EdgeInsets.fromLTRB(12, 10, 16, 10);
  static const placeTile = Size.square(44);
  static const placeTileR = BorderRadius.all(Radius.circular(14));
  static const placeIcon = 22.0;
  static Color placeGround(AppColors c) => AppSeller.renew(c);
  static Color placeMark(AppColors c) => AppSeller.renewWords(c);

  static const chatTop = AppSpacing.s8;
  static const chatPad = EdgeInsets.symmetric(horizontal: 4, vertical: 8);
  static TextStyle chatWords(AppTextStyles t) => t.bodyStrong.copyWith(
    fontSize: 16,
    height: 22 / 16,
    color: AppMarket.ink(t),
  );
  static const toggle = Size(52, 32);
  static const toggleR = BorderRadius.all(Radius.circular(16));
  static const togglePad = EdgeInsets.all(3);
  static const toggleDot = 26.0;
  static const toggleDotColor = AppPalette.white;
  static Color toggleRest(AppColors c) => c.borderStrong;

  static const noteTop = AppSpacing.s12;
  static const notePad = EdgeInsets.all(14);
  static const noteR = AppRadius.cardR;
  static const noteIcon = AppSize.icon;
  static const noteGap = AppSpacing.s12;
  static TextStyle note(AppTextStyles t) => AppMarket.distance(t);

  // ── The sheets ─────────────────────────────────────────────────────────────
  static const sheetR = AppMarket.sheetR;
  static const sheetPad = EdgeInsets.fromLTRB(20, 12, 20, 16);
  static const sheetTop = AppSpacing.s8;
  static const sheetRow = 60.0;
  static const sheetRowPad = EdgeInsets.symmetric(vertical: 8);
  static const sheetTile = Size.square(40);
  static const sheetTileR = BorderRadius.all(Radius.circular(12));
  static const sheetIcon = AppSize.icon;
  static TextStyle sheetWords(AppTextStyles t, Color on) =>
      t.bodyStrong.copyWith(fontSize: 16, height: 22 / 16, color: on);

  static const models = 0.8;
  static const modelsHead = EdgeInsets.fromLTRB(20, 12, 20, 0);
  static const modelsSearchTop = AppSpacing.s8;
  static const modelsPad = EdgeInsets.fromLTRB(20, 8, 20, 16);
  static const modelRow = 68.0;
  static const modelRowPad = EdgeInsets.symmetric(vertical: 7);
  static const modelRowTile = Size(48, 54);
  static const modelRowTileR = BorderRadius.all(Radius.circular(14));
  static const modelRowPhoto = EdgeInsets.all(5);
  static const modelsWaiting = 6;

  /// The model list asks the server this long after the last letter.
  static const typingRest = Duration(milliseconds: 300);
}
