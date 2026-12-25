import 'package:flutter/widgets.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The measurements of the exchange and sell flow.
///
/// A height here is the height at the default text size: anything that holds
/// words grows with them.
/// ─────────────────────────────────────────────────────────────────────────────
class AppExchange {
  const AppExchange._();

  /// The largest the title over the steps is drawn, as a multiple of its size.
  ///
  /// It is already the largest type on the page, and the header does not scroll
  /// away: at 1.6 a title of two lines would take half a small phone.
  static const maxTitleScale = 1.3;

  /// One line of the progress bar, and how much of the ink a step still to come
  /// is drawn in.
  static const step = 4.0;
  static const stepRest = 0.20;

  static const search = 52.0;
  static const chip = 44.0;

  static const popularCard = Size(252, 84);
  static const popularPhoto = Size(47, 62);

  static const brand = 96.0;
  static const brandLogo = 44.0;
  static const brandColumns = 4;

  /// From [largeText] up, a name such as "Motorola" no longer fits a quarter of
  /// the page.
  static const brandColumnsLargeText = 3;
  static const largeText = 1.2;

  static const modelRow = 96.0;
  static const modelTile = Size(64, 76);
  static const modelPhoto = EdgeInsets.all(8);

  /// The numbered circle in "How it works".
  static const bullet = 36.0;
}
