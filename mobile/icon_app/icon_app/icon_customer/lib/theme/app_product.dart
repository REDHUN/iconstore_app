import 'package:flutter/widgets.dart';

import 'app_palette.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The measurements of the product page, from the navy stage down to the bar.
///
/// Named by what they are in the drawing. A height here is the height at the
/// default text size: anything that holds words grows with them.
/// ─────────────────────────────────────────────────────────────────────────────
class AppProduct {
  const AppProduct._();

  /// The box a photo is fitted into, in the middle of the stage.
  static const photo = Size(222, 315);

  /// The navy, from the top of the screen to where the page ends under the
  /// sheet, on the phone in the drawing. A phone with a taller status bar, or
  /// larger type, gets a taller one.
  static const stage = 500.0;

  /// The least there is between the bar and the photo.
  static const stageLead = 8.0;

  /// Under the photo, for the line that says what it shows. Kept whether or not
  /// there is such a line, so that the page does not move when a colour changes.
  static const stageFoot = 55.0;

  // Under a photo with a transparent background: the second of the two shadows
  // in the app. It follows the outline of the phone.
  static const shade = AppPalette.heroShadow;
  static const shadeBlur = 16.0;
  static const shadeDrop = Offset(0, 14);

  /// A storage, grade or other option.
  static const option = 72.0;

  /// The ring round what is chosen.
  static const ring = 2.0;

  /// A colour, and the ring round the chosen one with its white gap.
  static const colour = 44.0;
  static const colourRing = 56.0;

  /// The line through a colour that is sold out, and the light edge that lets
  /// it be seen on a dark one.
  static const slash = 2.0;
  static const slashEdge = 5.0;

  static const exchange = 152.0;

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
  static const morePhoto = EdgeInsets.fromLTRB(24, 24, 24, 14);

  /// The button on the bar, on a phone [barWidth] wide. A narrower phone gives
  /// it the same share.
  static const barButton = Size(204, 52);
  static const barWidth = 412.0;
}
