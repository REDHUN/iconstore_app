import 'package:flutter/widgets.dart';

import 'app_colors.dart';
import 'app_masthead.dart';
import 'app_palette.dart';
import 'app_typography.dart';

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

  /// The square a logo is fitted into. The files have white all round the logo,
  /// an eighth of their width or more, so the logo itself is about 36 wide. The
  /// corners of the square reach the ring: clip them, and draw the ring on top.
  static const brandLogo = 48.0;

  // Just Landed.
  static const shelfCard = 164.0;

  /// The tinted panel behind a product photo: 164 wide, 190 high.
  static const panelAspect = 164 / 190;

  /// Round a cut-out on that panel, and in the flash sale. The file has clear
  /// room of its own round the phone, so this much is enough to keep the phone
  /// off the edges.
  static const cutout = EdgeInsets.all(4);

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

  // Shop by Budget: a panel 372 wide and 288 high. The first step and the last,
  // the phone on each, and how many there may be before they are a row of chips.
  static const stepFirst = 72.0;
  static const stepLast = 144.0;
  static const stepPhone = Size(50, 104);
  static const maxSteps = 5;

  /// Above the panel's heading, and above the phone on the last step.
  static const stairsTop = 19.0;
  static const stairsPhoneTop = 40.0;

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

  // Flash Sale: a navy block 372 wide with two white cards, 164 wide, in it.
  static const salePhotoAspect = panelAspect;

  /// Round a photo with a background, which has the phone up to its edges.
  static const salePhoto = EdgeInsets.fromLTRB(16, 32, 16, 12);

  /// How strongly a phone that is sold out is still drawn.
  static const saleSoldOut = 0.5;
  static const saleDot = 13.0;

  // Top Selling Devices: a card 372 wide and 204 high, and rows 105 high.
  static const leader = 204.0;

  /// The phone on it, and the share of a narrower card it keeps.
  static const leaderPhoto = 132.0;
  static const leaderPhotoShare = 0.355;

  /// How much larger a cut-out is drawn there. What goes past its share is the
  /// clear room in the file.
  static const leaderCutout = 1.25;
  static const sellerTab = 36.0;
  static const sellerPhoto = Size(68, 76);
  static const sellerNumberWidth = 30.0;
  static const sellerGap = 14.0;

  static TextStyle leaderPrice(AppTextStyles t) =>
      t.price.copyWith(fontSize: 20, height: 26 / 20);

  /// "No. 1 best seller" and "38% off".
  static TextStyle sellerWord(AppTextStyles t) =>
      t.label.copyWith(fontSize: 13, height: 18 / 13);

  static TextStyle sellerName(AppTextStyles t) =>
      t.cardTitle.copyWith(fontSize: 16, height: 21 / 16);

  static TextStyle sellerNumber(AppTextStyles t) =>
      t.priceSmall.copyWith(fontSize: 20, height: 26 / 20);

  /// The accent in small type on a brand's tint, deepened until it reads there.
  static Color accentOnTint(AppColors c) =>
      Color.lerp(c.accent, c.textPrimary, 0.15)!;

  static TextStyle saleName(AppTextStyles t) =>
      t.cardTitle.copyWith(fontSize: 15, height: 20 / 15);

  static TextStyle salePrice(AppTextStyles t) =>
      t.price.copyWith(fontSize: 17, height: 22 / 17);

  /// A figure of the countdown. Tabular, so that the row does not twitch as the
  /// seconds run from 11 to 10.
  static TextStyle saleFigure(AppTextStyles t) => t.price.copyWith(
    fontSize: 22,
    height: 28 / 22,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static TextStyle saleUnit(AppTextStyles t) =>
      t.bodySmall.copyWith(fontSize: 12, height: 18 / 12);

  /// "Ends in", on the navy: the accent, lifted until small type is easy to
  /// read there.
  static Color saleEnds(AppColors onNavy) =>
      Color.lerp(onNavy.accent, onNavy.textPrimary, 0.25)!;

  /// The panel behind the steps: between the two palest surfaces, so that the
  /// first step still stands out from it.
  static Color stairs(AppColors c) =>
      Color.lerp(c.surfaceMuted, c.surfaceSelected, 0.5)!;

  static TextStyle stepAmount(AppTextStyles t) =>
      t.price.copyWith(fontSize: 17, height: 24 / 17);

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
