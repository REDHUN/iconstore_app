import 'package:flutter/material.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The one definition of every colour the iCON design names.
///
/// `AppColors` reads its brand values from here, `IconPalette` aliases
/// `AppColors`, and `IconColors` and `IconBrand` alias `IconPalette`, so there
/// is exactly one hex per colour in the codebase however a widget spells its
/// way to it, and a change lands everywhere at once.
///
/// This file used to carry a second scale as well — its own `screenPadding`,
/// `sectionGap`, `radiusCard`, `minTap` and type styles, which disagreed with
/// `IconSpace`, `IconRadius`, `IconSize` and `IconType` by 4dp here and 8dp
/// there. Ten of those members had no references at all and the rest had one
/// or two; the one that was live put the trust strip on a 20dp gutter while
/// every other section on the home page sat on 16. They are gone. Space,
/// radius, size and type live in `core/design.dart`, and only there.
///
/// Nothing but colour belongs in this file.
/// ─────────────────────────────────────────────────────────────────────────────
class AppTokens {
  const AppTokens._();

  /// Dark green. Buttons, headers, active states, the flash-sale ground.
  static const primary = Color(0xFF0E3B2C);

  /// Lime. Badges, small highlights, and text or icons on [primary] only —
  /// never a fill behind body text, where it cannot carry contrast.
  static const accent = Color(0xFFD7F171);

  /// A quiet lime wash, for soft accent surfaces on white. Unlike [accent] it
  /// is pale enough to sit behind text, which is what the iCON Renewed chip
  /// needs.
  static const accentSoft = Color(0xFFF2FBD6);

  /// Content rendered on top of [accent] or [accentSoft]. Dark green, not
  /// white: lime cannot carry white text.
  static const onAccent = Color(0xFF0D382B);

  /// The page ground.
  static const background = Color(0xFFFFFFFF);

  /// The tint behind product photography and under pastel tiles.
  static const surface = Color(0xFFF4F5F2);

  /// Hairline borders on cards, fields and tiles.
  static const border = Color(0xFFE6E9E3);

  /// Body and heading text.
  static const text = Color(0xFF111412);

  /// Secondary text. 4.5:1 on [background], so it is legible at caption size.
  static const textMuted = Color(0xFF5F6B64);

  /// Confirmations and savings.
  static const success = Color(0xFF1E6B3A);

  /// The condition chip on a product card. The store sells phones in three
  /// conditions and each gets its own pair, so no two of them can be read as
  /// the same thing:
  ///
  ///  * Brand New — a green tint, the colour of something factory sealed.
  ///  * iCON Renewed — the brand's own lime wash, because it is the store's
  ///    own programme rather than a generic grade.
  ///  * Pre-Owned — grey.
  ///
  /// The three differ in hue *and* in lightness, so they are still told apart
  /// where colour is not: green mid, lime light, grey dark-neutral.
  static const chipNewBackground = Color(0xFFE3F1EA);
  static const chipNewText = Color(0xFF1E5A40);
  static const chipRenewedBackground = accentSoft;
  static const chipRenewedText = onAccent;
  static const chipUsedBackground = Color(0xFFEEF0EC);
  static const chipUsedText = Color(0xFF3E4A43);
}
