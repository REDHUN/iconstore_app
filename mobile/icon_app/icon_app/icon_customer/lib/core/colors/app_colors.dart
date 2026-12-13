import 'package:flutter/material.dart';

import '../../theme/app_tokens.dart';

/// Single source of truth for every colour, scrim, shadow, and gradient helper
/// used across the iCON customer application.
class AppColors {
  const AppColors._();

  // ── Brand ──────────────────────────────────────────────────────────────────
  /// Dark forest green: primary buttons, headers, selected states, active icons.
  static const Color primary = AppTokens.primary;

  /// Pressed / deep variant of [primary].
  static const Color primaryDeep = Color(0xFF082018);

  /// Soft dark-green surface for avatars and dark header wells.
  static const Color primarySoftDark = Color(0xFF1B4135);

  /// Mid-tone green used by brand illustrations and accent highlights.
  static const Color midGreen = Color(0xFF2E6B52);

  /// Light green tint for soft branded containers.
  static const Color primarySoft = Color(0xFFEDF3F0);

  /// Soft premium lime accent. Used on dark green or as highlight badges.
  static const Color accent = AppTokens.accent;

  /// Quiet lime wash for soft accent surfaces on white.
  static const Color accentSoft = AppTokens.accentSoft;

  // ── Backgrounds & Surfaces ─────────────────────────────────────────────────
  /// Pure white page ground in light mode.
  static const Color background = AppTokens.background;

  /// Pure white card, sheet, app bar, search field and nav bar surface.
  static const Color card = AppTokens.background;

  /// Subtle off-white ground used behind the splash mark.
  static const Color splashBackground = Color(0xFFFCFCFC);

  /// Neutral light panel behind product photos.
  static const Color imageBackground = AppTokens.surface;

  /// Faintly tinted fill for unselected chips and inert tracks.
  static const Color fill = Color(0xFFF4F5F4);

  // ── Merchandising Pastels (Categories & Budget Tiles) ──────────────────────
  static const Color pastelLilac = Color(0xFFE9E4F7);
  static const Color pastelBlue = Color(0xFFDDE8FA);
  static const Color pastelMint = Color(0xFFE2F3EC);
  static const Color pastelPeach = Color(0xFFFFEEDF);
  static const Color pastelRose = Color(0xFFFDE6E6);
  static const Color pastelSlate = Color(0xFFEFEFEA);

  /// Deep neutral surface for secondary wells.
  static const Color surfaceDeep = Color(0xFFF1F1F1);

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
  static const Color textPrimary = AppTokens.text;

  /// Captions, metadata, hints, inactive labels.
  static const Color textSecondary = AppTokens.textMuted;

  /// Disabled text and placeholder glyphs.
  static const Color textDisabled = Color(0xFF9CA3AF);

  /// Content rendered on top of [primary].
  static const Color onPrimary = Color(0xFFFFFFFF);

  /// Content rendered on top of [accent].
  static const Color onAccent = AppTokens.onAccent;

  /// Secondary text rendered on dark green brand surfaces.
  static const Color mutedOnDark = Color(0xFFA7BDB2);

  // ── Borders & Dividers ─────────────────────────────────────────────────────
  /// Card borders, input borders, nav bar top divider.
  static const Color border = AppTokens.border;

  /// Subtle outline around color swatches.
  static const Color swatchOutline = Color(0x26000000);

  /// Pin drop shadow under the map crosshair.
  static const Color shadowPin = Color(0x47000000);

  /// Quieter divider line inside cards and lists.
  static const Color divider = Color(0xFFF1F1F1);

  // ── Status & Semantic ──────────────────────────────────────────────────────
  static const Color success = AppTokens.success;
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
