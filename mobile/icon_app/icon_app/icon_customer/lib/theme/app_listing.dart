import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'app_colors.dart';
import 'app_login.dart';
import 'app_market.dart';
import 'app_masthead.dart';
import 'app_palette.dart';
import 'app_product.dart';
import 'app_radius.dart';
import 'app_repair.dart';
import 'app_spacing.dart';
import 'app_theme_colors.dart';
import 'app_typography.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The page of one ad: its measurements, and what it does not share with the
/// Marketplace, whose words, cards and shadows it wears.
///
/// Drawn for a screen 412 wide and 915 high.
/// ─────────────────────────────────────────────────────────────────────────────
class AppListing {
  const AppListing._();

  // ── Colour ─────────────────────────────────────────────────────────────────
  static const _own = AppThemeColors.own;

  static bool _tints(AppColors c) =>
      c.actionPrimary == _own.actionPrimary && c.pageGround == _own.pageGround;

  /// Behind the phone, from the top of the screen to the foot of the photo.
  static LinearGradient stageGround(AppColors c) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: c.actionPrimary == _own.actionPrimary
        ? const [AppPalette.marketStageTop, AppPalette.headerVeilCard]
        : AppProduct.sky(c).colors,
  );

  static final light = RadialGradient(
    colors: [
      AppPalette.white.withValues(alpha: 0.9),
      AppPalette.white.withValues(alpha: 0),
    ],
  );

  static Color footShade(AppColors c) =>
      MarketColors.of(c).mark.withValues(alpha: 0.30);

  /// Over the top of a seller's own photo, down to the foot of the buttons. The
  /// clock is dark and the photo may be too, so behind the clock it stays strong.
  static final veil = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: const [0, 0.5, 1],
    colors: [
      AppPalette.white.withValues(alpha: 0.82),
      AppPalette.white.withValues(alpha: 0.62),
      AppPalette.white.withValues(alpha: 0),
    ],
  );

  static const dotsGround = AppPalette.white86;
  static Color dotRest(AppColors c) =>
      MarketColors.of(c).mark.withValues(alpha: 0.25);

  /// A tile of the details, and any other light card on the sheet.
  static Color tile(AppColors c) =>
      _tints(c) ? AppPalette.headerVeilCard : c.surfaceSelected;

  /// The drawing in it.
  static Color mark(AppColors c) => AppLogin.mark(c);

  /// The bill and the box, when there is at least one. The green of papers is
  /// not the shop's to choose.
  static const papersGround = AppPalette.marketPapersWash;
  static const papersMark = AppMarket.papers;
  static final papersLine = papersMark.withValues(alpha: 0.14);

  static LinearGradient safeGround(AppColors c) => _tints(c)
      ? const LinearGradient(
          colors: [AppPalette.marketSafeFrom, AppPalette.repairTile],
        )
      : AppRepair.promises(c);

  /// Behind Call, WhatsApp, Remove and Edit.
  static Color quietButton(AppColors c) => MarketColors.of(c).mapCardView;

  // ── The photo ──────────────────────────────────────────────────────────────
  /// The sheet covers the last [overlap] of it, which is also what is over the
  /// first line on the sheet. In the drawing the photo goes on for another 4,
  /// where nobody sees it.
  static const stage = 426.0;
  static const overlap = AppSpacing.s24;

  /// On a lower screen the photo is this much of it at the most, so that the
  /// price is always in sight.
  static const stageShare = 0.62;

  static double stageOf(double screen) => math.min(stage, screen * stageShare);

  /// A phone from the catalogue, and how far it stands from the foot of the
  /// photo.
  static const phone = 287.0;
  static const phoneFoot = 41.0;
  static const phoneSide = AppSpacing.page;

  /// Between the foot of the buttons and the phone.
  static const phoneTop = 6.0;
  static const lightRadius = 170.0;
  static const lightAt = 250.0;
  static const shadeHeight = 12.0;
  static const shadeWidth = 0.94;
  static const shadeBlur = 4.0;
  static const noPhoto = 160.0;

  static const dot = 6.0;
  static const dotOpen = 18.0;
  static const dotSide = 3.0;
  static const dotR = BorderRadius.all(Radius.circular(dot / 2));
  static const dotsPad = EdgeInsets.symmetric(horizontal: 7, vertical: 6);
  static const dotsFoot = 12.0;

  /// Between the dots and a phone that stands above them.
  static const dotsTop = AppSpacing.s8;

  /// From the foot of the photo to a phone that has the dots under it.
  static const phoneFootDots = overlap + dotsFoot + dot + 12 + dotsTop;

  // ── The bar at the top ─────────────────────────────────────────────────────
  static const bar = Duration(milliseconds: 200);
  static const barSide = 14.0;
  static const barGap = AppSpacing.s8;
  static const barDisc = AppProduct.barDisc;
  static const barDiscStrength = AppProduct.barDiscStrength;
  static const barIcon = 21.0;

  /// The words on it grow as far as the bar itself does.
  static const barMostText = AppMasthead.maxTextScale;
  static TextStyle barPrice(AppTextStyles t) =>
      t.button.copyWith(letterSpacing: -0.2, color: AppMarket.ink(t));
  static TextStyle barTitle(AppTextStyles t) => AppMarket.spec(t);

  static List<BoxShadow> barShadow(AppColors c) => [
    BoxShadow(
      color: MarketColors.of(c).shade.withValues(alpha: 0.10),
      blurRadius: 24,
      offset: const Offset(0, 6),
    ),
  ];

  // ── The sheet ──────────────────────────────────────────────────────────────
  static const sheetFoot = 28.0;
  static TextStyle price(AppTextStyles t) => t.priceLarge.copyWith(
    fontSize: 32,
    height: 38 / 32,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.8,
    color: AppMarket.ink(t),
  );
  static TextStyle posted(AppTextStyles t) => AppMarket.spec(t);
  static const postedGap = AppSpacing.s12;
  static const titleTop = AppSpacing.s4;
  static TextStyle title(AppTextStyles t) => t.sectionSmall.copyWith(
    fontSize: 21,
    height: 27 / 21,
    color: AppMarket.ink(t),
  );
  static const placeTop = AppSpacing.s8;
  static const placeIcon = 16.0;
  static const placeGap = 6.0;
  static TextStyle place(AppTextStyles t) => AppMarket.safeText(t);

  static TextStyle heading(AppTextStyles t) => t.sectionSmall.copyWith(
    fontSize: 19,
    height: 24 / 19,
    color: AppMarket.ink(t),
  );

  // ── Details ────────────────────────────────────────────────────────────────
  static const detailsTop = AppSpacing.s24;
  static const headingGap = 14.0;
  static const tileGap = 10.0;
  static const tileHeight = 108.0;
  static const tileR = AppRadius.panelR;
  static const tilePad = EdgeInsets.symmetric(horizontal: 16, vertical: 16);
  static const tileIcon = 22.0;
  static const tileLabelTop = AppSpacing.s12;
  static TextStyle tileLabel(AppTextStyles t) => AppMarket.spec(t);
  static TextStyle tileValue(AppTextStyles t) =>
      t.button.copyWith(height: 22 / 16, color: AppMarket.ink(t));

  static const papers = 66.0;
  static const papersPad = EdgeInsets.fromLTRB(16, 12, 10, 12);
  static const papersCircle = 24.0;
  static const papersTick = 14.0;
  static const papersGap = 10.0;
  static const papersRule = 32.0;
  static TextStyle papersValue(AppTextStyles t) =>
      t.button.copyWith(color: AppMarket.ink(t));

  // ── Description, seller, safety ────────────────────────────────────────────
  static const descriptionTop = 26.0;
  static const descriptionGap = AppSpacing.s8;
  static TextStyle description(AppTextStyles t) =>
      t.body.copyWith(height: 23 / 15, color: AppLogin.label(t).color);

  static const sellerTop = AppSpacing.s24;
  static const sellerR = AppMarket.cardR;
  static const sellerPad = EdgeInsets.all(AppSpacing.s16);
  static const sellerCircle = 52.0;
  static const sellerGap = 14.0;
  static const sellerLineTop = 2.0;
  static TextStyle sellerLetter(AppTextStyles t, Color on) =>
      t.price.copyWith(fontSize: 20, fontWeight: FontWeight.w600, color: on);

  static const safeTop = 14.0;
  static const safeR = AppMarket.cardR;
  static const safePicture = Size(80, 93);
  static const safePictureTop = 2.0;
  static const safeLineGap = AppSpacing.s8;

  static const reportTop = 10.0;
  static const reportIcon = 18.0;
  static const reportGap = AppSpacing.s8;
  static TextStyle report(AppTextStyles t) =>
      t.label.copyWith(letterSpacing: 0, color: AppMarket.quiet(t));

  // ── The other kinds of ad ──────────────────────────────────────────────────
  static const noteGap = AppSpacing.s16;
  static const notePad = EdgeInsets.all(AppSpacing.s16);
  static const noteIcon = 22.0;
  static const noteIconGap = AppSpacing.s12;
  static const noteTextTop = 2.0;
  static const noteDateTop = AppSpacing.s4;
  static TextStyle noteTitle(AppTextStyles t) => tileValue(t);
  static TextStyle noteText(AppTextStyles t) => AppMarket.safeText(t);
  static TextStyle noteDate(AppTextStyles t) => AppMarket.spec(t);
  static TextStyle noteWords(AppTextStyles t, Color on) =>
      t.bodyStrong.copyWith(color: on);

  static const statPad = EdgeInsets.symmetric(horizontal: 8, vertical: 14);
  static TextStyle statValue(AppTextStyles t) => t.price.copyWith(
    fontSize: 20,
    height: 26 / 20,
    fontWeight: FontWeight.w600,
    color: AppMarket.ink(t),
  );

  // ── The buttons at the foot ────────────────────────────────────────────────
  static const footPad = AppRepair.barPad;
  static const button = 56.0;
  static const buttonR = AppRadius.cardR;
  static const buttonGap = AppSpacing.s8;

  /// Before the wide button.
  static const buttonGapWide = AppSpacing.s12;
  static const call = 60.0;
  static const whatsApp = 78.0;
  static const remove = 56.0;
  static const buttonIcon = AppSize.icon;
  static const buttonWordTop = 1.0;
  static const buttonSide = AppSpacing.s4;
  static const chatSide = 10.0;
  static TextStyle buttonWord(AppTextStyles t, Color on) =>
      t.caption.copyWith(fontWeight: FontWeight.w600, color: on);
  static TextStyle chat(AppTextStyles t) =>
      t.button.copyWith(fontSize: 17, height: 24 / 17);

  // ── The report sheet ───────────────────────────────────────────────────────
  static const reportPad = EdgeInsets.fromLTRB(20, 16, 20, 16);
  static const reportTextTop = AppSpacing.s4;
  static const reportRowsTop = 14.0;
  static const reportRow = 54.0;
  static const reportRowGap = AppSpacing.s8;
  static const reportRowR = AppRadius.cardR;
  static const reportRowPad = EdgeInsets.symmetric(
    horizontal: AppSpacing.s16,
    vertical: AppSpacing.s8,
  );
  static TextStyle reason(AppTextStyles t) =>
      t.bodyStrong.copyWith(color: AppMarket.ink(t));
}
