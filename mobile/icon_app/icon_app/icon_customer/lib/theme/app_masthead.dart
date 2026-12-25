import 'package:flutter/widgets.dart';

import 'app_colors.dart';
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
