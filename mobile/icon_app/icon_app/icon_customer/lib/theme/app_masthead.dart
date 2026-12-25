import 'package:flutter/widgets.dart';

import 'app_colors.dart';
import 'app_palette.dart';
import 'app_radius.dart';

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

  /// The bar over a navy block: back, share, heart, bag.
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
  static LinearGradient veil({
    required double headerEnd,
    required double titleTop,
    required double height,
  }) {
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
