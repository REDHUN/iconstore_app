import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'app_colors.dart';
import 'app_login.dart';
import 'app_market.dart';
import 'app_palette.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_theme_colors.dart';
import 'app_typography.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The Repair pages: their measurements and what they do not share with the
/// Marketplace, whose words, cards, shadows and sky they wear.
///
/// Drawn for a screen 412 wide.
/// ─────────────────────────────────────────────────────────────────────────────
class AppRepair {
  const AppRepair._();

  // ── Colour ─────────────────────────────────────────────────────────────────
  static const _own = AppThemeColors.own;

  static bool _tints(AppColors c) =>
      c.actionPrimary == _own.actionPrimary && c.pageGround == _own.pageGround;

  /// Behind the picture of a service.
  static Color tile(AppColors c) =>
      _tints(c) ? AppPalette.repairTile : c.surfaceSelected;

  /// The number of a step on its circle, and the circle.
  static Color stepNumber(AppColors c) => AppLogin.mark(c);
  static Color stepGround(AppColors c) => MarketColors.of(c).mapCardView;
  static Color stepLine(AppColors c) => MarketColors.of(c).fieldEdge;

  /// The round light behind the boy.
  static LinearGradient light(AppColors c) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      AppPalette.white,
      _tints(c) ? AppPalette.loginLight : MarketColors.of(c).photoFoot,
    ],
  );

  /// Behind a service that has been chosen.
  static Color chosen(AppColors c) => _tints(c)
      ? AppPalette.repairChosen
      : Color.lerp(c.surface, c.actionPrimary, 0.06)!;

  /// The two promises.
  static LinearGradient promises(AppColors c) => _tints(c)
      ? const LinearGradient(
          colors: [AppPalette.repairPromiseFrom, AppPalette.repairPromiseTo],
        )
      : LinearGradient(
          colors: [
            Color.lerp(c.surface, c.actionPrimary, 0.24)!,
            Color.lerp(c.surface, c.actionPrimary, 0.12)!,
          ],
        );
  static Color promiseLine(AppColors c) =>
      MarketColors.of(c).mark.withValues(alpha: 0.18);

  /// "Change", in the accent where it can be read as words.
  static Color change(AppColors c) => AppLogin.change(c);

  /// The button at the foot of a page that cannot be pressed yet.
  static Color rest(AppColors c) =>
      _tints(c) ? AppPalette.splashTrack : c.surfaceSelected;

  // ── Type ───────────────────────────────────────────────────────────────────
  static TextStyle title(AppTextStyles t) => AppMarket.title(t);
  static TextStyle question(AppTextStyles t) =>
      t.flowTitle.copyWith(height: 31 / 26, color: AppMarket.ink(t));
  static TextStyle hint(AppTextStyles t) =>
      t.bodySmall.copyWith(color: AppMarket.quiet(t));
  static TextStyle service(AppTextStyles t) => t.caption.copyWith(
    fontSize: 12.5,
    height: 16 / 12.5,
    color: AppMarket.ink(t),
  );
  static TextStyle more(AppTextStyles t) =>
      t.buttonSmall.copyWith(color: AppMarket.ink(t));
  static TextStyle describe(AppTextStyles t) =>
      t.bodyStrong.copyWith(height: 20 / 15, color: AppMarket.ink(t));
  static TextStyle section(AppTextStyles t) =>
      t.section.copyWith(color: AppMarket.ink(t));
  static TextStyle brand(AppTextStyles t) => t.caption.copyWith(
    fontSize: 13,
    height: 18 / 13,
    color: AppMarket.ink(t),
  );
  static TextStyle letter(AppTextStyles t) =>
      t.section.copyWith(color: AppMarket.ink(t));
  static TextStyle howTitle(AppTextStyles t) =>
      t.sectionSmall.copyWith(color: AppMarket.ink(t));
  static TextStyle stepTitle(AppTextStyles t) =>
      t.buttonSmall.copyWith(color: AppMarket.ink(t));
  static TextStyle stepText(AppTextStyles t) => hint(t);
  static TextStyle number(AppTextStyles t, Color color) =>
      t.label.copyWith(letterSpacing: 0, color: color);

  // ── The title ──────────────────────────────────────────────────────────────
  static const titleTop = 9.0;

  /// How far the last button reaches into the margin, so that the drawing in it
  /// and not its tap ends near the page's edge.
  static const actionOut = AppSpacing.s8;

  // ── What needs fixing? ─────────────────────────────────────────────────────
  static const rowHeight = 138.0;

  /// The row as drawn. A narrower page and larger words leave the boy less.
  static const rowWidth = 372.0;
  static const words = 196.0;
  static const hintTop = 6.0;
  static const wordsFoot = 7.0;

  /// A row without the boy has no need of his height.
  static const wordsTopAlone = AppSpacing.s8;
  static const wordsFootAlone = AppSpacing.s16;

  /// Where the light and the boy are, from the row's left and top. The file has
  /// clear room round him: what is seen of him starts at [boyFrom].
  static const lightAt = Rect.fromLTWH(211, 20, 160, 160);
  static const boyAt = Rect.fromLTWH(175, -1, 230.5, 266);
  static const boyFrom = 208.0;
  static const boyPicture = 'welcome_4';

  /// A narrower screen has no boy, and he does not get smaller than this.
  static const boyScreen = 360.0;
  static const boyLeast = 0.6;

  /// How large the boy is in a row [width] wide, with words that take [scale]
  /// times their room. 0 is no boy.
  static double boyScale(double width, double scale, double screen) {
    if (screen < boyScreen) return 0;
    final fit =
        (width - words * math.max(1, scale) - (boyFrom - words)) /
        (rowWidth - boyFrom);
    return fit < boyLeast ? 0 : math.min(1, fit);
  }

  // ── The services ───────────────────────────────────────────────────────────
  static const cardR = AppRadius.heroCardR;
  static const first = 8;
  static const gridPad = EdgeInsets.fromLTRB(6, 18, 6, 0);
  static const sheetGridPad = EdgeInsets.symmetric(horizontal: AppSpacing.s12);
  static const tileSize = 72.0;

  /// The tile in a column of [width]: on a very narrow phone it is smaller, so
  /// that the tiles never touch.
  static double tileSizeIn(double width) =>
      math.min(tileSize, width - AppSpacing.s4);
  static const tileR = BorderRadius.all(Radius.circular(22));
  static const picture = 60.0;
  static const icon = 28.0;
  static const nameTop = 6.0;
  static const nameLines = 2;

  /// Between two names side by side.
  static const nameSide = 2.0;
  static const rowGap = 10.0;
  static const moreTop = 2.0;
  static const moreFoot = AppSpacing.s16;
  static const moreIcon = 18.0;
  static const describeRow = 56.0;
  static const describeIcon = AppSize.icon;
  static const describePad = EdgeInsets.fromLTRB(20, 8, 20, 8);
  static const ruleSide = 6.0;

  /// Four side by side, twice as many on a wide screen, and half as many for
  /// large text: at twice the size a name does not fit under its picture.
  static int columns(double width, double scale) =>
      (width >= 700 ? 8 : 4) ~/ (scale > 1.3 ? 2 : 1);

  // ── The brands ─────────────────────────────────────────────────────────────
  static const sectionTop = 28.0;
  static const sectionHintTop = 2.0;
  static const sectionGap = 14.0;
  static const brandCard = 96.0;
  static const brandR = AppRadius.panelR;
  static const brandGap = 10.0;
  static const brandName = 18.0;
  static const brandTop = AppSpacing.s8;
  static const brandNameFoot = 14.0;
  static const brandSide = AppSpacing.s4;

  /// A logo covers this much, in square points.
  static const logoArea = 980.0;
  static const logoMost = Size(60, 44);

  /// How high a file is shown that cannot be looked at.
  static const logoFile = 34.0;

  /// How wide a file is read to find the logo on it, and from which value of
  /// red, green and blue on a point counts as white.
  static const logoProbe = 256;
  static const logoWhite = 246;

  // ── How it works ───────────────────────────────────────────────────────────
  static const howTop = AppSpacing.s16;
  static const howPad = EdgeInsets.all(AppSpacing.s20);
  static const howGap = AppSpacing.s12;
  static const step = 32.0;
  static const stepGap = 14.0;
  static const stepFoot = 18.0;
  static const stepTextTop = 1.0;
  static const stepLineGap = 2.0;

  static const pageFoot = AppMarket.pageFoot;

  // ── The three pages after it: the top ──────────────────────────────────────
  static TextStyle pageTitle(AppTextStyles t, Color on) => t.title.copyWith(
    fontSize: 24,
    height: 30 / 24,
    letterSpacing: -0.5,
    color: on,
  );

  /// The same with a line right under it.
  static TextStyle pageTitleClose(TextStyle title) =>
      title.copyWith(height: 28 / 24);
  static TextStyle stepWords(AppTextStyles t, Color on) =>
      AppMarket.distance(t).copyWith(color: on);
  static TextStyle stepName(AppTextStyles t, Color on) =>
      AppMarket.place(t).copyWith(color: on);

  /// "Step 1 of 3", beside what the step is about.
  static const stepQuiet = 0.88;

  static const topPad = 7.0;
  static const back = AppSize.iconCircle;
  static const backGround = AppPalette.white86;
  static const backSide = AppSpacing.s16;
  static const backGap = AppSpacing.s12;
  static const stepTop = 15.0;
  static const barsTop = AppSpacing.s8;
  static const bars = 4.0;
  static const barsGap = 6.0;
  static const barsR = BorderRadius.all(Radius.circular(bars / 2));
  static const topFoot = AppSpacing.s16;

  /// A step that is still to come: the colour of the others, as strong as this.
  /// White on a dark sky needs more of it to be seen.
  static const barRest = 0.14;
  static const barRestDark = 0.28;

  /// On a screen as low as this, a phone on its side, the step stands beside the
  /// title.
  static const lowScreen = 480.0;

  static const sheetR = BorderRadius.vertical(
    top: Radius.circular(sheetRadius),
  );
  static const sheetRadius = AppRadius.sheet;

  // ── What they share ────────────────────────────────────────────────────────
  static TextStyle heading(AppTextStyles t) => pageTitle(t, AppMarket.ink(t));

  /// "Select Series", "More repair services".
  static TextStyle subheading(AppTextStyles t) =>
      t.button.copyWith(fontSize: 17, height: 22 / 17, color: AppMarket.ink(t));

  /// Small quiet words: "Your device", "41 models", "from".
  static TextStyle small(AppTextStyles t) => AppMarket.spec(t);
  static TextStyle under(AppTextStyles t) => AppMarket.hint(t);

  static const pagePadTop = AppSpacing.s24;
  static const headingGap = 14.0;
  static const flowCardR = AppMarket.cardR;

  static const chosenRow = 68.0;
  static const chosenTile = 44.0;
  static const chosenTileR = BorderRadius.all(Radius.circular(14));
  static const chosenPicture = 36.0;
  static const chosenIcon = AppSize.icon;
  static const chosenLogo = 620.0;
  static const chosenLogoMost = Size(32, 30);
  static const chosenPad = EdgeInsets.fromLTRB(12, 10, 16, 10);
  static const chosenHalfPad = EdgeInsets.fromLTRB(12, 10, 8, 10);
  static const chosenRule = 36.0;
  static TextStyle chosenWords(AppTextStyles t) =>
      t.body.copyWith(height: 20 / 15, color: AppMarket.hint(t).color);
  static TextStyle chosenName(AppTextStyles t) =>
      t.buttonSmall.copyWith(letterSpacing: 0, color: AppMarket.ink(t));
  static TextStyle changeWords(AppTextStyles t, Color on) =>
      t.label.copyWith(letterSpacing: 0, color: on);
  static TextStyle changeSmall(AppTextStyles t, Color on) =>
      AppMarket.place(t).copyWith(color: on);

  static const searchTop = 14.0;
  static const search = 50.0;
  static const searchPad = 18.0;
  static const searchIcon = AppSize.icon;
  static const gridTop = AppSpacing.s16;
  static const gap = 10.0;

  /// Three side by side, more on a wide screen and fewer for large text.
  static int cards(double width, double scale) =>
      switch ((width >= 700, scale > 1.3)) {
        (true, true) => 4,
        (true, false) => 6,
        (false, true) => 2,
        (false, false) => 3,
      };

  // ── Select Brand ───────────────────────────────────────────────────────────
  static TextStyle cardName(AppTextStyles t) => t.label.copyWith(
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    color: AppMarket.ink(t),
  );
  static const brandBig = 110.0;
  static const brandBigTop = 10.0;
  static const brandBigName = 20.0;
  static const brandBigFoot = 14.0;
  static const brandBigSide = 6.0;
  static const brandBigLogo = 1250.0;
  static const brandBigMost = Size(72, 50);
  static const brandBigFile = 46.0;

  // ── Select Model ───────────────────────────────────────────────────────────
  static const partTop = AppSpacing.s20;
  static const pillsTop = 10.0;
  static const pill = 44.0;
  static const pillRow = AppSize.minTap;
  static const pillPad = EdgeInsets.symmetric(horizontal: 17);
  static const pillGap = AppSpacing.s8;
  static TextStyle pillWords(AppTextStyles t, Color on) =>
      t.label.copyWith(letterSpacing: 0, color: on);
  static const modelsTop = AppSpacing.s12;
  static TextStyle modelName(AppTextStyles t) =>
      cardName(t).copyWith(height: 18 / 14);
  static const model = 162.0;
  static const modelLine = 18.0;
  static const modelPhoto = 98.0;
  static const modelSide = AppSpacing.s8;

  /// How much of its room the outline takes that stands for a missing photo.
  static const noPhoto = 0.8;

  /// Round a photo on a white piece of its own.
  static const platePad = EdgeInsets.all(AppSpacing.s8);

  /// Over the photo and between it and the name: closer together where a name
  /// takes two lines, so that the card stays as high as it is.
  static double modelTop(int lines) => lines > 1 ? 10 : 16;
  static double modelNameTop(int lines) => lines > 1 ? 8 : 12;

  // ── Select Services ────────────────────────────────────────────────────────
  static const device = 84.0;
  static const devicePhoto = Size(50, 60);
  static const devicePad = EdgeInsets.fromLTRB(14, 10, 16, 10);
  static const deviceGap = 14.0;
  static TextStyle deviceName(AppTextStyles t) =>
      t.button.copyWith(fontSize: 17, height: 23 / 17, color: AppMarket.ink(t));
  static const firstCardTop = 14.0;
  static const cardGap = AppSpacing.s12;

  /// How much larger than usual the words may be before a card puts its button
  /// under them.
  static const roomyScale = 1.3;

  static const priced = 108.0;
  static const pricedTile = Size(76, 84);
  static const pricedTileNarrow = 60.0;
  static const pricedNarrow = 350.0;
  static const pricedTileR = BorderRadius.all(Radius.circular(18));
  static const pricedPicture = 62.0;
  static const pricedPad = AppSpacing.s12;
  static const pricedGap = 14.0;
  static const pricedLineTop = 3.0;
  static const pricedLine = 2.0;
  static TextStyle pricedName(AppTextStyles t) => t.button.copyWith(
    height: 22 / 16,
    letterSpacing: 0,
    color: AppMarket.ink(t),
  );
  static TextStyle from(AppTextStyles t) =>
      AppMarket.hint(t).copyWith(height: 24 / 14);
  static TextStyle price(AppTextStyles t) => t.price.copyWith(
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w600,
    color: AppMarket.ink(t),
  );
  static TextStyle off(AppTextStyles t) =>
      t.caption.copyWith(fontWeight: FontWeight.w600, color: AppMarket.papers);
  static TextStyle warranty(AppTextStyles t) => AppMarket.papersWords(t);
  static const priceGap = 6.0;
  static const tick = 14.0;
  static const tickGap = 5.0;

  /// The small i. It can be tapped this far round it, over the card and not a
  /// part of it.
  static const info = 17.0;
  static const infoTap = AppSize.minTapText;
  static const infoGap = 11.0;

  /// Between the i and the round button of a row.
  static const infoEnd = 9.0;

  static const add = 40.0;
  static const addPad = 14.0;
  static const addLeast = 66.0;
  static const addLine = 1.5;
  static const addTick = AppSize.iconSm;
  static const addTickGap = 6.0;
  static const addTop = AppSpacing.s8;
  static TextStyle addWords(AppTextStyles t, Color on) =>
      t.label.copyWith(letterSpacing: 0, color: on);

  static const promiseTop = AppSpacing.s16;
  static const promisePad = 14.0;
  static const promiseTile = 34.0;
  static const promiseTileR = AppRadius.smallR;
  static const promiseIcon = 18.0;
  static const promiseTitleTop = 10.0;
  static TextStyle promiseTitle(AppTextStyles t) => t.label.copyWith(
    height: 19 / 14,
    letterSpacing: 0,
    color: AppMarket.ink(t),
  );
  static TextStyle promiseText(AppTextStyles t) => AppMarket.distance(t);

  static const quotesTop = AppSpacing.s24;
  static const quotesGap = AppSpacing.s12;
  static const quote = 76.0;
  static const quoteSide = AppSpacing.s12;
  static const quoteFoot = AppSpacing.s8;
  static const quoteTile = 52.0;
  static const quoteTileR = BorderRadius.all(Radius.circular(16));
  static const quotePicture = 42.0;
  static const quoteIcon = 22.0;
  static const quoteWarrantyTop = 1.0;
  static const quoteAdd = 38.0;
  static const quoteAddSide = 15.0;
  static const quoteAddIcon = AppSize.iconTab;
  static TextStyle quoteName(AppTextStyles t) => chosenName(t);

  /// Where a service that was chosen before comes to stand when the page opens.
  static const showAt = 0.3;

  // ── About a service ────────────────────────────────────────────────────────
  static const aboutPad = EdgeInsets.fromLTRB(20, 4, 20, 20);
  static const aboutGap = 14.0;
  static const aboutTextTop = AppSpacing.s16;
  static const aboutMetaTop = AppSpacing.s12;
  static const aboutButtonTop = AppSpacing.s20;
  static TextStyle aboutText(AppTextStyles t) =>
      t.body.copyWith(color: AppMarket.quiet(t));
  static TextStyle aboutMeta(AppTextStyles t) =>
      t.label.copyWith(letterSpacing: 0, color: AppMarket.ink(t));

  // ── The bar at the foot ────────────────────────────────────────────────────
  static const barPad = 14.0;
  static const barButton = Size(176, 56);
  static const barButtonR = AppRadius.cardR;
  static const barGap = AppSpacing.s12;
  static TextStyle barCount(AppTextStyles t) => small(t);
  static TextStyle barTotal(AppTextStyles t) => t.price.copyWith(
    fontSize: 20,
    height: 26 / 20,
    fontWeight: FontWeight.w600,
    color: AppMarket.ink(t),
  );
  static List<BoxShadow> barShadow(AppColors c) => [
    BoxShadow(
      color: MarketColors.of(c).shade.withValues(alpha: 0.10),
      blurRadius: 24,
      offset: const Offset(0, -8),
    ),
  ];
}
