import 'package:flutter/material.dart';

/// Single source of truth for every colour, scrim, shadow, and gradient helper
/// used across the iCON customer application.
class AppColors {
  const AppColors._();

  // ── Brand ──────────────────────────────────────────────────────────────────
  /// Dark forest green: primary buttons, headers, selected states, active icons.
  static const Color primary = Color(0xFF0D3225);

  /// Pressed / deep variant of [primary].
  static const Color primaryDeep = Color(0xFF082018);

  /// Soft dark-green surface for avatars and dark header wells.
  static const Color primarySoftDark = Color(0xFF1B4135);

  /// Mid-tone green used by brand illustrations and accent highlights.
  static const Color midGreen = Color(0xFF2E6B52);

  /// Light green tint for soft branded containers.
  static const Color primarySoft = Color(0xFFEDF3F0);

  /// Bright lime accent. Used on dark green or as highlight badges.
  static const Color accent = Color(0xFFC8F531);

  /// Quiet lime wash for soft accent surfaces on white.
  static const Color accentSoft = Color(0xFFF2FBD6);

  /// Secondary soft brand fill alias.
  static const Color secondary = accentSoft;

  // ── Backgrounds & Surfaces ─────────────────────────────────────────────────
  /// Pure white page ground in light mode.
  static const Color background = Color(0xFFFFFFFF);

  /// Pure white card, sheet, app bar, search field and nav bar surface.
  static const Color card = Color(0xFFFFFFFF);

  /// Subtle off-white ground used behind the splash mark.
  static const Color splashBackground = Color(0xFFFCFCFC);

  /// Neutral light panel behind product photos.
  static const Color imageBackground = Color(0xFFF7F7F7);

  /// Neutral muted surface alias for cards, fields, and wells.
  static const Color surfaceMuted = imageBackground;

  /// Faintly tinted fill for unselected chips and inert tracks.
  static const Color fill = Color(0xFFF4F5F4);

  /// Light fill alias for chip and icon wells.
  static const Color surfaceFill = fill;

  /// Deep neutral surface for secondary wells.
  static const Color surfaceDeep = Color(0xFFF1F1F1);

  /// Header bar ground surface.
  static const Color headerSurface = background;

  /// Header pill/badge track surface.
  static const Color headerTrack = fill;

  /// Header brand green accent.
  static const Color headerGreen = primary;

  /// Pure white alias for content on dark surfaces.
  static const Color white = Color(0xFFFFFFFF);

  /// Translucent white alias for pager indicators on photos.
  static const Color white60 = Color(0x99FFFFFF);

  /// Pure black alias.
  static const Color black = Color(0xFF000000);

  /// Subtle black drop shadow alias.
  static const Color black26 = Color(0x42000000);

  /// Transparent colour alias.
  static const Color transparent = Color(0x00000000);

  // ── Text & Icons ───────────────────────────────────────────────────────────
  /// Primary text, titles, prices.
  static const Color textPrimary = Color(0xFF111111);

  /// Primary ink text alias.
  static const Color ink = textPrimary;

  /// Soft dark-green surface alias for avatars on dark cards.
  static const Color inkSoft = primarySoftDark;

  /// Header ink text alias.
  static const Color headerInk = textPrimary;

  /// Body copy text alias.
  static const Color textBody = Color(0xFF6B7280);

  /// Captions, metadata, hints, inactive labels.
  static const Color textSecondary = Color(0xFF6B7280);

  /// Muted text & metadata alias.
  static const Color textMuted = textSecondary;

  /// Muted header text alias.
  static const Color headerMuted = textSecondary;

  /// Disabled text and placeholder glyphs.
  static const Color textDisabled = Color(0xFF9CA3AF);

  /// Content rendered on top of [primary].
  static const Color onPrimary = Color(0xFFFFFFFF);

  /// Content rendered on top of [accent].
  static const Color onAccent = Color(0xFF0D3225);

  /// Secondary text rendered on dark green brand surfaces.
  static const Color mutedOnDark = Color(0xFFA7BDB2);

  /// Secondary text rendered on dark green brand surfaces alias.
  static const Color textMutedOnDark = mutedOnDark;

  // ── Borders & Dividers ─────────────────────────────────────────────────────
  /// Card borders, input borders, nav bar top divider.
  static const Color border = Color(0xFFEAEAEA);

  /// Header divider border alias.
  static const Color headerBorder = border;

  /// Subtle outline around color swatches.
  static const Color swatchOutline = Color(0x26000000);

  /// Pin drop shadow under the map crosshair.
  static const Color shadowPin = Color(0x47000000);

  /// Quieter divider line inside cards and lists.
  static const Color divider = Color(0xFFF1F1F1);

  // ── Status & Semantic ──────────────────────────────────────────────────────
  static const Color success = Color(0xFF16803C);
  static const Color successSoft = Color(0xFFE8F5EC);
  static const Color error = Color(0xFFDC2626);
  static const Color errorSoft = Color(0xFFFDECEC);
  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFDF4E6);

  // ── Shimmer ────────────────────────────────────────────────────────────────
  static const Color shimmerBase = Color(0xFFEDEDED);
  static const Color shimmerHighlight = Color(0xFFF9F9F9);

  // ── Scrims & Shadows ───────────────────────────────────────────────────────
  static const Color shadowSubtle = Color(0x1F000000); // black12
  static const Color scrimLight = Color(0x42000000); // black26
  static const Color scrimDark = Color(0x8A000000); // black54

  // ── Dark Theme Surfaces & Content ──────────────────────────────────────────
  static const Color darkBackground = Color(0xFF0A1711);
  static const Color darkCard = Color(0xFF12241C);
  static const Color darkImageBackground = Color(0xFF172C23);
  static const Color darkBorder = Color(0xFF24382E);
  static const Color darkTextPrimary = Color(0xFFEAF2E6);
  static const Color darkTextSecondary = Color(0xFF9DB0A5);

  /// Parses an optional `#RRGGBB` or `#AARRGGBB` hex string from the backend,
  /// returning [fallback] when empty or malformed.
  static Color fromHex(Object? value, Color fallback) {
    final s = '${value ?? ''}'.replaceAll('#', '').trim();
    if (s.length == 6) {
      final v = int.tryParse('FF$s', radix: 16);
      return v == null ? fallback : Color(v);
    }
    if (s.length == 8) {
      final v = int.tryParse(s, radix: 16);
      return v == null ? fallback : Color(v);
    }
    return fallback;
  }
}
