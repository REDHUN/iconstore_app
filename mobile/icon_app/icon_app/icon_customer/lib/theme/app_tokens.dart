import 'package:flutter/material.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The Store design tokens, as the Store home v6 design specifies them.
///
/// This file is the single definition of every value the design names. It is
/// deliberately *not* a second palette sitting beside the app's existing one:
/// [AppColors] and [IconDesign] read their brand values from here, so there is
/// one hex per colour in the codebase and a change lands everywhere at once.
/// A widget may use either surface; they cannot disagree.
/// ─────────────────────────────────────────────────────────────────────────────
class AppTokens {
  const AppTokens._();

  // ── Colour ─────────────────────────────────────────────────────────────────

  /// Dark green. Buttons, headers, active states, the flash-sale ground.
  static const primary = Color(0xFF0E3B2C);

  /// Lime. Badges, small highlights, and text or icons on [primary] only —
  /// never a fill behind body text, where it cannot carry contrast.
  static const accent = Color(0xFFD7F171);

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

  /// The condition chip on a product card: green tint for a new phone, grey
  /// for a refurbished one, so the two are told apart by lightness as well as
  /// by hue.
  static const chipNewBackground = Color(0xFFE3F1EA);
  static const chipNewText = Color(0xFF1E5A40);
  static const chipUsedBackground = Color(0xFFEEF0EC);
  static const chipUsedText = Color(0xFF3E4A43);

  // ── Type ───────────────────────────────────────────────────────────────────

  /// Screen titles.
  static const screenTitle = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    height: 1.2,
    color: text,
  );

  /// Section headings.
  static const sectionTitle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    height: 1.25,
    color: text,
  );

  /// Card and row titles.
  static const cardTitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.15,
    height: 1.3,
    color: text,
  );

  static const body = TextStyle(fontSize: 14, height: 1.42, color: text);

  static const caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.35,
    color: textMuted,
  );

  /// The selling price.
  static const price = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    height: 1.15,
    color: text,
  );

  // ── Space, on an 8-pt grid ─────────────────────────────────────────────────

  /// The horizontal gutter of the screen.
  static const screenPadding = 20.0;

  /// The gap between two top-level sections.
  static const sectionGap = 32.0;

  /// The padding inside a card.
  static const cardPadding = 8.0;
  static const cardPaddingWide = 12.0;

  // ── Radius ─────────────────────────────────────────────────────────────────

  static const radiusCard = 20.0;
  static const radiusTile = 14.0;
  static const radiusControl = 12.0;
  static const radiusPill = 999.0;

  // ── Touch ──────────────────────────────────────────────────────────────────

  /// The smallest a tappable area may be, whatever it looks like.
  static const minTap = 44.0;
}
