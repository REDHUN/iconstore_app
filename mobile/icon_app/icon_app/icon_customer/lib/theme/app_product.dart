import 'package:flutter/widgets.dart';

import 'app_colors.dart';
import 'app_palette.dart';
import 'app_theme_colors.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The measurements of the product page, from the photo stage down to the bar.
///
/// Named by what they are in the drawing. A height here is the height at the
/// default text size: anything that holds words grows with them.
/// ─────────────────────────────────────────────────────────────────────────────
class AppProduct {
  const AppProduct._();

  /// The box a photo is fitted into, in the middle of the stage. Square, as
  /// most product photos are: in a narrow box they are fitted to its width and
  /// the phone comes out small. An upright photo still gets the full height.
  static const photo = Size.square(310);

  /// The stage, from the top of the screen to where the page ends under the
  /// sheet, on the phone in the drawing. A phone with a taller status bar, or
  /// larger type, gets a taller one.
  static const stage = 522.0;

  /// The least there is between the bar and the photo.
  static const stageLead = 8.0;

  /// Under the photo, for the small photos and the line that says what is
  /// shown. Kept whether or not there are any, so that the page does not move
  /// when a colour changes.
  static const stageFoot = 84.0;

  /// The stage itself, and the light on it behind the phone.
  static LinearGradient sky(AppColors colors) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      skyTop(colors),
      _ownMain(colors)
          ? AppPalette.stageFoot
          : Color.lerp(AppPalette.white, colors.mainInk, 0.05)!,
    ],
  );

  /// The blue it starts with, or as pale a tint of the shop's own main colour.
  static Color skyTop(AppColors colors) => _ownMain(colors)
      ? AppPalette.stageTop
      : Color.lerp(AppPalette.white, colors.mainInk, 0.20)!;

  /// The name of the chosen colour, beside the word "Colour".
  static Color mark(AppColors colors) =>
      _ownMain(colors) ? AppPalette.stageMark : colors.mainInk;

  static bool _ownMain(AppColors colors) =>
      colors.actionPrimary == AppThemeColors.own.actionPrimary;

  static final light = RadialGradient(
    radius: 0.62,
    colors: [
      AppPalette.white.withValues(alpha: 0.62),
      AppPalette.white.withValues(alpha: 0),
    ],
  );

  /// The white circle behind an icon on the stage, and how much of the stage
  /// comes through it.
  static const barDisc = 44.0;
  static const barDiscStrength = 0.88;

  /// A small photo under the large one, the gap to the next, and the ring round
  /// the one on show.
  static const thumb = 56.0;
  static const thumbGap = 8.0;
  static const thumbRing = 2.0;

  // Under a photo with a transparent background: the second of the two shadows
  // in the app. It follows the outline of the phone.
  static const shade = AppPalette.headerCardShadow;
  static const shadeBlur = 16.0;
  static const shadeDrop = Offset(0, 14);

  /// A storage, grade or other option.
  static const option = 72.0;

  /// The ring round what is chosen.
  static const ring = 2.0;

  /// A colour, and the ring round the chosen one with its white gap.
  static const colour = 44.0;
  static const colourRing = 56.0;

  /// The line through a colour that is sold out, and how much of the colour is
  /// left under it. Only a little is taken: faded further, black reads as grey
  /// and red as pink, and those are other colours a phone could come in.
  static const slash = 2.0;
  static const soldOutStrength = 0.78;

  /// A colour shown as a photo of the phone in it, on an upright tile. They
  /// stand in one row that slides, and at this width the last one in sight is
  /// cut by the edge of the screen, which says that there are more.
  static const colourPhoto = Size(80, 100);
  static const colourPhotoGap = 14.0;
  static const colourPhotoZoom = 1.2;

  /// What such a tile is made of: the colour of the phone on it, very pale, so
  /// that a green phone stands on green and a blue one on blue. A colour with
  /// next to no hue, black, white or silver, gets the page's own pale ground.
  static Color colourTile(Color colour, AppColors colors) {
    final hsl = HSLColor.fromColor(colour);
    // Saturation says little about a near-black or near-white; the distance
    // between its strongest and weakest part does.
    final hue = [colour.r, colour.g, colour.b]..sort();
    if (hue.last - hue.first < 0.05) return colors.surfaceMuted;
    return hsl
        .withSaturation(hsl.saturation.clamp(0.35, 0.60))
        .withLightness(0.93)
        .toColor();
  }

  /// Over such a tile when that colour is out of stock: how dark it goes, and how
  /// solid the pale band with the words is. The phone can still be made out, and
  /// the words can always be read.
  static const soldOutShade = 0.60;
  static const soldOutBand = 0.94;

  /// A colour as the back of a phone has it: lit from the top left. Slight, or
  /// it would be another colour than the one the catalogue names.
  static LinearGradient finish(Color colour) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color.lerp(colour, AppPalette.white, 0.20)!,
      colour,
      Color.lerp(colour, AppPalette.night, 0.10)!,
    ],
  );

  /// The edge of that circle: a deeper shade of itself, so that white and
  /// silver do not melt into the page and no other colour wears a grey outline.
  static Color finishEdge(Color colour) =>
      Color.lerp(colour, AppPalette.night, 0.16)!;

  static const exchange = 152.0;

  /// Peach, or as pale a tint of the shop's own accent.
  static LinearGradient exchangeGround(AppColors colors) => LinearGradient(
    colors: colors.accent == AppThemeColors.own.accent
        ? const [AppPalette.exchangeFrom, AppPalette.exchangeTo]
        : [
            Color.lerp(AppPalette.white, colors.accent, 0.08)!,
            Color.lerp(AppPalette.white, colors.accent, 0.24)!,
          ],
  );

  /// The phone's share of the exchange card.
  static const exchangePhone = 0.32;

  /// The shape of its picture, and how much of it is below the card's edge.
  static const exchangePhoneAspect = 482 / 760;
  static const exchangePhoneSunk = 0.30;
  static const exchangeArrow = 32.0;

  static const highlight = 132.0;

  // More phones to look at.
  static const moreCard = 146.0;
  static const morePanel = 157.0;
  static const morePhoto = EdgeInsets.fromLTRB(4, 10, 4, 4);

  /// The button on the bar, on a phone [barWidth] wide. A narrower phone gives
  /// it the same share.
  static const barButton = Size(204, 52);
  static const barWidth = 412.0;
}
