import 'package:flutter/widgets.dart';

import '../../theme/app_palette.dart';
import '../../theme/app_tokens.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// **Deprecated.** The pre-redesign colour names, bridged onto the Onyx &
/// silver palette.
///
/// This class used to be the app's palette. It is now a translation table: each
/// member resolves to a raw value in [AppPalette], so the ~100 screens written
/// against these names re-skinned to Midnight navy & tangerine without one of them being
/// edited.
///
/// Because they are `static const` they cannot follow a palette switch — they
/// are frozen to Midnight navy. A screen still reading them is a screen that will not
/// re-theme, which is the whole point of retiring them: as each screen moves to
/// `context.colors` it drops its import here, and this file goes with the last
/// one. `tool/check_theme_tokens.sh --report` counts what is left.
///
/// Nothing new may reference this class.
/// ─────────────────────────────────────────────────────────────────────────────
class LegacyColors {
  const LegacyColors._();

  // ── Brand ──────────────────────────────────────────────────────────────────
  /// Was dark forest green, then black. Now midnight navy.
  static const Color primary = AppTokens.primary;

  /// The pressed state of [primary].
  static const Color primaryDeep = AppPalette.navyPressed;

  /// A dark panel for avatars and image wells on a dark header.
  static const Color primarySoftDark = AppPalette.navyDeep;

  /// Was a mid green for illustrations and highlights. Now tangerine.
  static const Color midGreen = AppPalette.tangerine;

  /// A soft branded container. Now a silver tint; in Midnight navy & tangerine a container
  /// is told apart by its hairline, not by a brand tint.
  static const Color primarySoft = AppPalette.navyTint10;

  /// Was lime. Now tangerine.
  static const Color accent = AppTokens.accent;

  /// A pale accent ground.
  static const Color accentSoft = AppTokens.accentSoft;

  // ── Backgrounds & surfaces ─────────────────────────────────────────────────
  static const Color background = AppTokens.background;
  static const Color card = AppPalette.white;
  static const Color splashBackground = AppPalette.legacySplashGround;

  /// The neutral panel behind a product photo.
  static const Color imageBackground = AppPalette.navyTint05;

  /// The fill of an unselected chip or an inert track.
  static const Color fill = AppPalette.navyTint05;

  // ── Merchandising tiles ────────────────────────────────────────────────────
  /// The six pastels the old category and budget tiles used are gone: Onyx &
  /// silver gives the product photo the colour and leaves the tile neutral.
  /// They all resolve to the same two silvers so the tiles read as one family
  /// until the merchandising widgets are rebuilt against `context.colors`.
  static const Color pastelLilac = AppPalette.navyTint05;
  static const Color pastelBlue = AppPalette.navyTint10;
  static const Color pastelMint = AppPalette.navyTint05;
  static const Color pastelPeach = AppPalette.navyTint10;
  static const Color pastelRose = AppPalette.navyTint05;
  static const Color pastelSlate = AppPalette.navyTint10;

  static const Color surfaceDeep = AppPalette.navyTint10;

  static const Color white = AppPalette.white;

  /// Translucent white, for a pager indicator sitting on a photo.
  static const Color white60 = AppPalette.white60;

  static const Color black = AppPalette.navyInk;

  /// A translucent ink wash. Not a shadow: the redesign has none.
  static const Color black26 = AppPalette.navyWash26;

  static const Color transparent = AppPalette.transparent;

  // ── Text & icons ───────────────────────────────────────────────────────────
  static const Color textPrimary = AppTokens.text;
  static const Color textSecondary = AppTokens.textMuted;

  /// Captions and helper text. 4.9:1 on [background].
  static const Color textTertiary = AppPalette.navyGrey55;

  /// Disabled text and struck-through MRP.
  static const Color textDisabled = AppPalette.navyGrey40;

  static const Color onPrimary = AppPalette.white;
  static const Color onAccent = AppTokens.onAccent;

  /// Supporting text on a dark surface.
  static const Color mutedOnDark = AppPalette.navyOnInverse;

  // ── Borders & dividers ─────────────────────────────────────────────────────
  static const Color border = AppTokens.border;
  static const Color borderStrong = AppPalette.navyTint40;

  /// The ring around a colour swatch.
  static const Color swatchOutline = AppPalette.navyTint40;

  /// The drop shadow under the map crosshair. The one shadow left in the app,
  /// and it sits on a Google map rather than on app chrome.
  static const Color shadowPin = AppPalette.mapPinShadow;

  static const Color divider = AppPalette.navyTint20;

  // ── Status & semantic ──────────────────────────────────────────────────────
  static const Color success = AppTokens.success;
  static const Color successSoft = AppPalette.greenWash;
  static const Color error = AppPalette.red;
  static const Color errorSoft = AppPalette.redWash;
  static const Color warning = AppPalette.amber;
  static const Color warningSoft = AppPalette.amberWash;

  // ── Shimmer ────────────────────────────────────────────────────────────────
  static const Color shimmerBase = AppPalette.navyTint20;
  static const Color shimmerHighlight = AppPalette.navyShimmerHigh;

  // ── Scrims ─────────────────────────────────────────────────────────────────
  /// Kept so the few `shadowSubtle` call sites still compile while they are
  /// migrated. It resolves to a scrim, not a shadow — the redesign has none.
  static const Color shadowSubtle = AppPalette.navyWash12;
  static const Color scrimLight = AppPalette.navyWash26;
  static const Color scrimDark = AppPalette.navyWash54;

  // ── Dark surfaces ──────────────────────────────────────────────────────────
  /// Neutral darks, ready for the dark palette. Previously these were greens.
  static const Color darkBackground = AppPalette.navyInk;
  static const Color darkCard = AppPalette.navyDeep;
  static const Color darkImageBackground = AppPalette.navyDeep;
  static const Color darkBorder = AppPalette.navyPressed;
  static const Color darkTextPrimary = AppPalette.white;
  static const Color darkTextSecondary = AppPalette.navyOnInverse;

  /// Parses a `#RRGGBB` / `#AARRGGBB` hex string from the backend.
  ///
  /// Moved to [AppPalette.fromHex]; this forwards so the product-swatch call
  /// sites keep working.
  static Color fromHex(Object? value, Color fallback) =>
      AppPalette.fromHex(value, fallback);
}
