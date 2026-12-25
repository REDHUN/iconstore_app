import 'app_palette.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// **Deprecated.** The pre-redesign token names, bridged onto the Midnight navy & tangerine
/// palette.
///
/// Before the redesign this file held the app's hexes. It now holds nothing but
/// aliases: each member points at a raw value in [AppPalette], so the old
/// screens re-skinned to Midnight navy & tangerine the moment the palette landed, without
/// 101 files changing at once.
///
/// These are `static const`, which means they cannot follow a palette switch —
/// they are frozen to Midnight navy. That is exactly why they are deprecated: a screen
/// still reading them is a screen that will not re-theme. Each one goes as its
/// screens move to `context.colors`, and this file goes with the last of them.
///
/// Nothing new may reference this class. Ask for a role on `context.colors`.
/// ─────────────────────────────────────────────────────────────────────────────
class AppTokens {
  const AppTokens._();

  /// Was dark green, then black. Now midnight navy: primary buttons,
  /// headers, active states.
  static const primary = AppPalette.navy;

  /// Was lime, then bronze. Now tangerine: the one accent, used to mark and
  /// to signal urgency rather than to fill large areas.
  static const accent = AppPalette.tangerine;

  /// Was a lime wash. Now a champagne wash, pale enough to sit behind text.
  static const accentSoft = AppPalette.tangerineWash;

  /// Content on [accent] or [accentSoft].
  static const onAccent = AppPalette.white;

  /// The page canvas. White, like `pageGround`: these aliases cannot follow the
  /// palette, so they have to be kept in step with it by hand.
  static const background = AppPalette.white;

  /// The tint behind product photography.
  static const surface = AppPalette.navyTint05;

  /// Hairline borders on cards, fields and tiles.
  static const border = AppPalette.navyTint20;

  static const text = AppPalette.navyInk;

  /// Secondary text. 6.4:1 on [background].
  static const textMuted = AppPalette.navyGrey65;

  static const success = AppPalette.green;

  /// The condition chip on a product card. In Midnight navy & tangerine the three grades no
  /// longer carry three hues — only iCON Renewed is marked, in bronze, and the
  /// other two are neutral and told apart by weight and wording.
  static const chipNewBackground = AppPalette.navyTint05;
  static const chipNewText = AppPalette.navyInk;
  static const chipRenewedBackground = AppPalette.tangerineWash;
  static const chipRenewedText = AppPalette.tangerine;
  static const chipUsedBackground = AppPalette.navyTint10;
  static const chipUsedText = AppPalette.navyGrey55;
}
