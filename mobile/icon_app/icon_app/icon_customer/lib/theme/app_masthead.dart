import 'package:flutter/widgets.dart';

import 'app_colors.dart';
import 'app_header.dart';
import 'app_palette.dart';
import 'app_radius.dart';
import 'app_spacing.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The measurements and the glass of a tall navy block: the home masthead, the
/// product stage, the exchange header.
///
/// They live together because they only make sense together. The foot of a
/// folder tab has to meet the panel at the panel's own top edge, and the white
/// sheet has to overlap the navy by exactly its own radius or a sliver of navy
/// shows in the corner.
/// ─────────────────────────────────────────────────────────────────────────────
class AppMasthead {
  const AppMasthead._();

  /// A folder tab — Store, Marketplace, Repair — above the panel it opens.
  static const tabHeight = 46.0;

  /// The rounding of a folder tab's top corners.
  static const tabRadius = 18.0;

  /// The outward curve where a folder tab runs into the panel.
  static const tabFoot = 14.0;

  /// The panel's bottom corners, and the top corners of the white sheet.
  static const sheetRadius = AppRadius.sheet;

  /// How far the white sheet is drawn up over the navy.
  static const sheetOverlap = sheetRadius;

  static const sheetR = BorderRadius.vertical(
    top: Radius.circular(sheetRadius),
  );

  /// The bar over the product stage: back, share, heart, bag.
  static const barHeight = 56.0;

  /// Row of Brand New / iCON Renewed.
  static const underlineTabHeight = 48.0;

  /// The line under the chosen one.
  static const underline = 2.0;

  /// The logo, the bell and the bag.
  static const logoRow = 56.0;

  // The hero: one tall card in the middle, one either side.
  static const heroCard = Size(230, heroCardHeight);
  static const heroCardHeight = 276.0;

  /// From the middle of one card to the middle of the next.
  static const heroStep = 236.0;
  static const heroNeighbourScale = 0.90;
  static const heroNeighbourStrength = 0.55;

  /// Between the header and the card.
  static const heroGap = 18.0;
  static const heroButton = 44.0;

  /// How far the picture behind the masthead is blurred.
  static const heroBlur = 44.0;

  /// And how much larger than the masthead it is drawn.
  static const heroSpread = 1.2;

  /// Under the hero card: one of the two shadows in the app.
  static const lift = [
    BoxShadow(
      color: AppPalette.heroShadow,
      blurRadius: 32,
      spreadRadius: -8,
      offset: Offset(0, 14),
    ),
  ];

  /// The same on a light header, where the one above is a dark smudge.
  static const liftLight = [
    BoxShadow(
      color: AppPalette.headerCardShadow,
      blurRadius: 36,
      offset: Offset(0, 18),
    ),
  ];

  // The picture and the animation Odoo can put behind the tabs. Both are drawn
  // for a screen this wide with the tabs starting this far down, and are scaled
  // to the real screen and moved to the real tabs.
  static const artWidth = 412.0;
  static const artTabs = 44.0;
  static const pictureHeight = 310.0;
  static const animationHeight = 262.0;

  /// How much of the picture's foot fades away, so that it ends nowhere.
  static const pictureFade = 0.20;

  /// Past this text size the rows grow and the animation would be behind the
  /// words, so it is left out.
  static const animationTextScale = 1.3;

  // Which hero card is showing.
  static const dash = 12.0;
  static const dashOpen = 28.0;
  static const dashHeight = 3.0;
  static Color dashRest(Color ink) => ink.withValues(alpha: 0.45);

  // The folder is a pane of glass over whatever is behind it: white, strongest
  // where the light would catch it and almost gone at the foot.
  static const _fillTop = 0.17;
  static const _fillBottom = 0.05;
  static const _edgeTop = 0.60;
  static const _edgeBottom = 0.08;

  /// A rule drawn on the glass, such as the one under the condition tabs.
  static const _rule = 0.16;

  static LinearGradient folderFill(Color ink) =>
      _fade(ink, _fillTop, _fillBottom);

  static LinearGradient folderEdge(Color ink) =>
      _fade(ink, _edgeTop, _edgeBottom);

  /// The blue the folder is made of on the home page.
  ///
  /// Solid, not glass: over a photograph glass takes the photograph's colour,
  /// and behind a grey or copper phone the header turned grey. Null in a palette
  /// whose chrome is white, which has no navy to be made of and keeps the glass.
  static LinearGradient? panel(AppColors c) => c.headerGround == c.surface
      ? null
      : LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.45, 1],
          colors: _isNavy(c)
              ? const [
                  AppPalette.panelLight,
                  AppPalette.panelMid,
                  AppPalette.panelFoot,
                ]
              : [
                  Color.lerp(c.headerGround, AppPalette.white, 0.10)!,
                  c.headerGround,
                  Color.lerp(c.headerGround, AppPalette.night, 0.45)!,
                ],
        );

  /// What the tabs stand on: the near-black the panel stands out from.
  static Color behindTabs(AppColors c) =>
      c.headerGround == c.surface ? c.surfaceInverse : _behind(c);

  /// The panel and what is behind it were drawn for the app's navy, and are its
  /// own blues. In a theme from Odoo they are the same steps of the shop's
  /// colour.
  static bool _isNavy(AppColors c) => c.headerGround == AppPalette.navyDeep;

  static Color _behind(AppColors c) => _isNavy(c)
      ? AppPalette.night
      : Color.lerp(c.headerGround, AppPalette.black, 0.68)!;

  /// The icon of the open tab. The accent alone is too close in strength to the
  /// blue under it, so it is lifted towards the white of the word beside it.
  static Color openIcon(AppColors c) =>
      Color.lerp(c.accent, c.textPrimary, 0.35)!;

  /// How strongly a tab's icon is tinted inside its lines.
  static const iconTint = 0.24;

  /// The names and icons that are not open, in a colour the shop has chosen.
  /// The app's own have a quieter ink of their own.
  static const restStrength = 0.80;

  static Color rule(Color ink) => ink.withValues(alpha: _rule);

  /// The search field on the masthead. A palette whose chrome is white has no
  /// dark to look through, and gets its ordinary fill.
  static Color field(AppColors c) => c.surface.computeLuminance() < 0.5
      ? AppPalette.nightGlass
      : c.surfaceMuted;

  /// The dark over the hero picture.
  ///
  /// Strong behind the tabs and the search, weakest round the card so its light
  /// shows, and strong again behind the words. The three heights are in the
  /// masthead's own pixels, because large type moves the words and the dark has
  /// to go with them. At the design size these are the approved stops: 0, 26,
  /// 36, 47, 66, 79 and 100 per cent.
  ///
  /// Under a header from Odoo ([look]) its two colours take the place of the
  /// dark down to the search field. A light one goes on in white below that, for
  /// dark words.
  static LinearGradient veil({
    required double headerEnd,
    required double titleTop,
    required double height,
    HeaderLook? look,
  }) {
    if (look != null) {
      return _lookVeil(
        look,
        headerEnd: headerEnd,
        titleTop: titleTop,
        height: height,
      );
    }
    double between(double t) => headerEnd + (titleTop - headerEnd) * t;
    Color dark(double strength) => AppPalette.night.withValues(alpha: strength);
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: [
        0,
        headerEnd * 0.70 / height,
        headerEnd * 0.97 / height,
        between(0.24) / height,
        between(0.69) / height,
        titleTop / height,
        1,
      ],
      colors: [
        dark(0.90),
        dark(0.91),
        dark(0.84),
        dark(0.50),
        dark(0.46),
        dark(0.74),
        dark(0.90),
      ],
    );
  }

  static LinearGradient _lookVeil(
    HeaderLook look, {
    required double headerEnd,
    required double titleTop,
    required double height,
  }) {
    final searchEnd = headerEnd - AppSpacing.s16;
    // No cards under it: only the header itself.
    if (titleTop >= height) return look.sky(end: searchEnd, height: height);
    double between(double t) => headerEnd + (titleTop - headerEnd) * t;
    Color dark(double strength) => AppPalette.night.withValues(alpha: strength);
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: [
        0,
        searchEnd / height,
        headerEnd / height,
        between(0.24) / height,
        between(0.69) / height,
        titleTop / height,
        1,
      ],
      colors: [
        look.top,
        look.bottom,
        if (look.light) ...[
          AppPalette.headerVeilTop.withValues(alpha: 0.92),
          AppPalette.headerVeilCard.withValues(alpha: 0.84),
          AppPalette.headerVeilCardFoot.withValues(alpha: 0.82),
          AppPalette.headerVeilWords.withValues(alpha: 0.92),
          AppPalette.headerVeilFoot.withValues(alpha: 0.97),
        ] else ...[
          dark(0.84),
          dark(0.50),
          dark(0.46),
          dark(0.74),
          dark(0.90),
        ],
      ],
    );
  }

  static LinearGradient _fade(Color c, double from, double to) =>
      LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          c.withValues(alpha: from),
          c.withValues(alpha: to),
        ],
      );

  /// The navy itself, darkening towards the sheet.
  static LinearGradient ground(AppColors c) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [c.surfaceInverse, c.inverseGroundEnd],
  );

  /// How much taller a masthead row is than its design size.
  ///
  /// One figure for the tabs, the logo row, the search bar and the collapsing
  /// header that reserves room for all of them, so they can never disagree
  /// about how tall the header is and leave the sliver a pixel short. Measured
  /// off the body size and capped at [maxTextScale]: past that an ever-taller
  /// header costs more of the page than it returns.
  static double scaleOf(BuildContext context) =>
      (MediaQuery.textScalerOf(context).scale(_probe) / _probe).clamp(
        1.0,
        maxTextScale,
      );

  static const maxTextScale = 1.6;
  static const _probe = 14.5;

  /// The outline of a folder: a tab [index] of [count] standing on a panel.
  ///
  /// Traced from the approved drawing (a 412 x 230 box) but worked out from the
  /// real [size]. [index] is a double because the tab slides: at 0.5 it stands
  /// half-way between the first and the second.
  static Path folder(
    Size size, {
    required double index,
    required int count,
    required double gutter,
    required double tabHeight,
  }) {
    final w = size.width;
    final h = size.height;
    final tab = (w - gutter * 2) / count;
    final left = gutter + tab * index;
    final right = left + tab;
    // On a screen too narrow for the full foot the curve tightens rather than
    // running off the edge.
    final foot = tabFoot.clamp(0.0, gutter);
    const top = tabRadius;
    const base = AppRadius.sheet;

    return Path()
      ..moveTo(0, tabHeight)
      ..lineTo(left - foot, tabHeight)
      ..quadraticBezierTo(left, tabHeight, left, tabHeight - foot)
      ..lineTo(left, top)
      ..quadraticBezierTo(left, 0, left + top, 0)
      ..lineTo(right - top, 0)
      ..quadraticBezierTo(right, 0, right, top)
      ..lineTo(right, tabHeight - foot)
      ..quadraticBezierTo(right, tabHeight, right + foot, tabHeight)
      ..lineTo(w, tabHeight)
      ..lineTo(w, h - base)
      ..quadraticBezierTo(w, h, w - base, h)
      ..lineTo(base, h)
      ..quadraticBezierTo(0, h, 0, h - base)
      ..close();
  }
}
