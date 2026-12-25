import 'package:flutter/widgets.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Corner radii, named by what they wrap.
///
/// Four steps and no more: a chip is a pill, a button is softly rounded, a card
/// is rounder, a hero surface is rounder still. Anything that needs a fifth
/// value is really one of these four.
/// ─────────────────────────────────────────────────────────────────────────────
class AppRadius {
  const AppRadius._();

  /// Stadium. Chips, pills, the sliding segment, the bottom-nav active pill.
  static const chip = 999.0;

  /// Buttons and input fields.
  static const button = 16.0;

  /// Product cards, banners, list tiles.
  static const card = 18.0;

  /// Panels, bottom sheets, the iCON Renewed panel.
  static const panel = 20.0;

  /// Hero surfaces: the quote card, the flagships tile.
  static const hero = 24.0;

  /// A small inner corner: a thumbnail inside a row, a badge.
  static const small = 10.0;

  static const chipR = BorderRadius.all(Radius.circular(chip));
  static const buttonR = BorderRadius.all(Radius.circular(button));
  static const cardR = BorderRadius.all(Radius.circular(card));
  static const panelR = BorderRadius.all(Radius.circular(panel));
  static const heroR = BorderRadius.all(Radius.circular(hero));
  static const smallR = BorderRadius.all(Radius.circular(small));

  /// A bottom sheet is rounded at the top only.
  static const sheetR = BorderRadius.vertical(top: Radius.circular(panel));
}
