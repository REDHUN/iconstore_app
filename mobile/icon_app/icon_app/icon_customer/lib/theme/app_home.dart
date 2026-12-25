import 'package:flutter/widgets.dart';

import 'app_colors.dart';
import 'app_masthead.dart';
import 'app_palette.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The measurements of the home page's sections, from the white sheet down.
///
/// Named by what they are in the drawing. A height here is the height at the
/// default text size: a tile that holds words grows with them.
/// ─────────────────────────────────────────────────────────────────────────────
class AppHome {
  const AppHome._();

  /// Between two sections of a page that opens with the hero.
  static const gap = 36.0;

  /// Above the first one. The curve of the white sheet has already left room.
  static const lead = gap - AppMasthead.sheetRadius;

  /// Between a heading's words and what they head.
  static const heading = 16.0;

  // Shop by Brand.
  static const brand = 64.0;
  static const brandRing = 2.0;

  /// The square a logo is fitted into. A wordmark comes with white above and
  /// below it, and is this wide.
  static const brandLogo = 32.0;

  // Just Landed.
  static const shelfCard = 164.0;

  /// The tinted panel behind a product photo: 164 wide, 190 high.
  static const panelAspect = 164 / 190;

  /// Clear of the heart, which sits in the top corner.
  static const panelPhoto = EdgeInsets.fromLTRB(20, 44, 20, 16);

  // Shop by Category: a row of two, and a row of three.
  static const tileLarge = 238.0;
  static const tileSmall = 166.0;
  static const tileInset = 16.0;
  static const tileInsetSmall = 14.0;

  // Find Your Kind of Phone.
  static const featureTall = 260.0;
  static const featureShort = 124.0;

  /// The part of a picture tile's width that is kept clear for its words.
  static const featureWords = 0.50;

  /// What the tall one's words get on a narrow phone: its picture is clear there.
  static const featureTallWords = 74.0;

  // Shop by Budget: the first step and the last, and the widest they go before
  // they are a row of chips again.
  static const stepFirst = 92.0;
  static const stepLast = 152.0;
  static const maxSteps = 5;

  // The checks block.
  static const checksPhone = Size(260, 299);

  /// The light behind it, which is larger and spreads past it on every side.
  static const checksLight = 360.0;
  static const checksDot = 14.0;
  static const checksHalo = 24.0;
  static const checksHaloOn = 32.0;

  // More from iCON: the drawing is 372 wide, and the phone keeps its share of
  // the card on a narrower screen.
  static const service = 172.0;
  static const serviceWidth = 372.0;
  static const servicePhone = 124.0;
  static const servicePhoneTop = 22.0;

  /// The widest its second line runs, at the default text size.
  static const serviceWords = 200.0;
  static const serviceTile = 130.0;

  /// The second line on a coloured tile, in the ink of the first.
  static Color quiet(Color ink) => ink.withValues(alpha: 0.80);

  /// Round a point on the checks phone.
  static Color halo(Color c) => c.withValues(alpha: 0.35);

  /// A dark block in the colours the server chose.
  ///
  /// The words on it are white whatever it sends, so a colour too pale to carry
  /// them is passed over for the app's own navy.
  static LinearGradient ground(AppColors c, {Object? from, Object? to}) {
    final own = AppMasthead.ground(c);
    final start = AppPalette.fromHex(from, own.colors.first);
    if (from == null || !isDark(start)) return own;
    final end = AppPalette.fromHex(to, start);
    return LinearGradient(
      begin: own.begin,
      end: own.end,
      colors: [start, isDark(end) ? end : start],
    );
  }

  /// Whether white can be read on [c] at 4.5:1.
  static bool isDark(Color c) => c.computeLuminance() < 0.18;
}
