import 'package:flutter/material.dart';

/// Whether a palette is a light or a dark one. Drives the status-bar icon
/// brightness and the few places that must flip rather than re-colour.
enum AppBrightness { light, dark }

/// ─────────────────────────────────────────────────────────────────────────────
/// Every colour the app can draw, named by the job it does rather than by what
/// it looks like.
///
/// A widget asks for `context.colors.textSecondary`, never for a grey. Swapping
/// [AppPalette.midnightNavyTangerineLight] for another palette re-colours the whole app
/// without one edit in a screen — that is the contract this class exists to
/// keep, and the debug palette switch in `app_theme.dart` is how we prove it
/// still holds.
///
/// Raw values live in `app_palette.dart` and nowhere else.
/// ─────────────────────────────────────────────────────────────────────────────
@immutable
class AppColors extends ThemeExtension<AppColors> {
  /// Light or dark. Not a colour, so it steps at t = 0.5 rather than lerping.
  final AppBrightness brightness;

  /// Primary buttons, selected pill, active segment, badges.
  final Color actionPrimary;

  /// The pressed state of a primary action.
  final Color actionPrimaryPressed;

  /// Text and icons drawn on [actionPrimary].
  final Color onActionPrimary;

  /// The page ground and the card ground. Both are the same white:
  /// a card is told apart by its hairline, not by a tint.
  final Color surface;

  /// The page canvas, behind the cards.
  ///
  /// A palette whose cards are told apart by a hairline sets this to the same
  /// white as [surface]; one whose cards float on a tint sets it a step down,
  /// and every scaffold follows with no screen-level edit.
  final Color pageGround;

  /// The ground of the top chrome block — the header, the service switcher and
  /// the row the search bar sits in.
  ///
  /// A palette that keeps its chrome on white sets this to [surface]; one with
  /// a coloured masthead sets it dark, and the chrome flips to its on-inverse
  /// roles by itself.
  final Color headerGround;

  /// Inactive tab track, subtle fills, the panel behind a product photo.
  final Color surfaceMuted;

  /// Selected tile ground, the active pill in the bottom nav,
  /// a disabled button's fill.
  final Color surfaceSelected;

  /// The Flash Sale strip, the exchange quote card, hero cards.
  final Color surfaceInverse;

  /// The bottom of the gradient that starts at [surfaceInverse].
  ///
  /// A tall navy block — the home masthead, the product stage, the exchange
  /// header — darkens towards the white sheet laid over it, which is what
  /// stops 500 px of one flat colour reading as an unfinished page. A block a
  /// few rows high stays flat and never asks for this.
  final Color inverseGroundEnd;

  /// Card and divider lines. At 1 logical pixel this is the app's only
  /// means of separation — there are no drop shadows anywhere.
  final Color borderHairline;

  /// Inputs, chips, outlined buttons.
  final Color border;

  /// Swatch ring, unselected radio, the dashed sold-out outline.
  final Color borderStrong;

  /// Headings, product names, prices.
  final Color textPrimary;

  /// Body and supporting text. Meets WCAG AA 4.5:1 on [surface].
  final Color textSecondary;

  /// Captions, labels, helper text. Meets AA on [surface].
  final Color textTertiary;

  /// Sold out, struck-through MRP. Below AA on purpose: it is never the
  /// only carrier of meaning, and it is always paired with a strike or the
  /// word "Sold out".
  final Color textDisabled;

  /// Text on [surfaceInverse].
  final Color textOnInverse;

  /// Supporting text on [surfaceInverse].
  final Color textOnInverseMuted;

  /// Bronze. iCON Renewed, the STORE label, eyebrows, trust icons.
  /// The one accent in the app; it marks, it does not fill.
  final Color accent;

  /// Champagne. The splash loader and accent labels on a dark ground,
  /// where [accent] is too dark to read.
  final Color accentSoft;

  /// A pale accent ground, for the one or two places a bronze label needs
  /// a fill behind it on white.
  final Color accentWash;

  /// Savings, % off, "You save", positive amounts in a breakdown.
  final Color success;

  /// A pale ground for a success message.
  final Color successWash;

  /// Out of stock, deductions, destructive actions.
  final Color danger;

  /// A pale ground for an error message.
  final Color dangerWash;

  /// Pending states and cautions that are not failures.
  final Color warning;

  /// A pale ground for a warning message.
  final Color warningWash;

  /// Behind bottom sheets and dialogs.
  final Color scrim;

  /// The outline colour handed to the Pixel mascot and the onboarding
  /// artwork, so illustrations re-theme with everything else.
  final Color illustrationInk;

  /// The resting colour of a loading placeholder.
  final Color shimmerBase;

  /// The sweep colour of a loading placeholder.
  final Color shimmerHighlight;

  /// Ink that reads on an [accent] fill — the numeral on the orange cart
  /// badge, the glyph on the filter button.
  ///
  /// Derived rather than stored: every palette's accent is a saturated mark
  /// colour, so the only question is whether it is dark enough to take white.
  /// A palette that one day ships a pale accent gets its own ink back without
  /// a new field to fill in.
  Color get onAccent =>
      accent.computeLuminance() > 0.5 ? textPrimary : const Color(0xFFFFFFFF);

  const AppColors({
    required this.brightness,
    required this.actionPrimary,
    required this.actionPrimaryPressed,
    required this.onActionPrimary,
    required this.surface,
    required this.pageGround,
    required this.headerGround,
    required this.surfaceMuted,
    required this.surfaceSelected,
    required this.surfaceInverse,
    required this.inverseGroundEnd,
    required this.borderHairline,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textDisabled,
    required this.textOnInverse,
    required this.textOnInverseMuted,
    required this.accent,
    required this.accentSoft,
    required this.accentWash,
    required this.success,
    required this.successWash,
    required this.danger,
    required this.dangerWash,
    required this.warning,
    required this.warningWash,
    required this.scrim,
    required this.illustrationInk,
    required this.shimmerBase,
    required this.shimmerHighlight,
  });

  @override
  AppColors copyWith({
    AppBrightness? brightness,
    Color? actionPrimary,
    Color? actionPrimaryPressed,
    Color? onActionPrimary,
    Color? surface,
    Color? pageGround,
    Color? headerGround,
    Color? surfaceMuted,
    Color? surfaceSelected,
    Color? surfaceInverse,
    Color? inverseGroundEnd,
    Color? borderHairline,
    Color? border,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? textDisabled,
    Color? textOnInverse,
    Color? textOnInverseMuted,
    Color? accent,
    Color? accentSoft,
    Color? accentWash,
    Color? success,
    Color? successWash,
    Color? danger,
    Color? dangerWash,
    Color? warning,
    Color? warningWash,
    Color? scrim,
    Color? illustrationInk,
    Color? shimmerBase,
    Color? shimmerHighlight,
  }) {
    return AppColors(
      brightness: brightness ?? this.brightness,
      actionPrimary: actionPrimary ?? this.actionPrimary,
      actionPrimaryPressed: actionPrimaryPressed ?? this.actionPrimaryPressed,
      onActionPrimary: onActionPrimary ?? this.onActionPrimary,
      surface: surface ?? this.surface,
      pageGround: pageGround ?? this.pageGround,
      headerGround: headerGround ?? this.headerGround,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      surfaceSelected: surfaceSelected ?? this.surfaceSelected,
      surfaceInverse: surfaceInverse ?? this.surfaceInverse,
      inverseGroundEnd: inverseGroundEnd ?? this.inverseGroundEnd,
      borderHairline: borderHairline ?? this.borderHairline,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      textDisabled: textDisabled ?? this.textDisabled,
      textOnInverse: textOnInverse ?? this.textOnInverse,
      textOnInverseMuted: textOnInverseMuted ?? this.textOnInverseMuted,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      accentWash: accentWash ?? this.accentWash,
      success: success ?? this.success,
      successWash: successWash ?? this.successWash,
      danger: danger ?? this.danger,
      dangerWash: dangerWash ?? this.dangerWash,
      warning: warning ?? this.warning,
      warningWash: warningWash ?? this.warningWash,
      scrim: scrim ?? this.scrim,
      illustrationInk: illustrationInk ?? this.illustrationInk,
      shimmerBase: shimmerBase ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      brightness: t < 0.5 ? brightness : other.brightness,
      actionPrimary: c(actionPrimary, other.actionPrimary),
      actionPrimaryPressed: c(actionPrimaryPressed, other.actionPrimaryPressed),
      onActionPrimary: c(onActionPrimary, other.onActionPrimary),
      surface: c(surface, other.surface),
      pageGround: c(pageGround, other.pageGround),
      headerGround: c(headerGround, other.headerGround),
      surfaceMuted: c(surfaceMuted, other.surfaceMuted),
      surfaceSelected: c(surfaceSelected, other.surfaceSelected),
      surfaceInverse: c(surfaceInverse, other.surfaceInverse),
      inverseGroundEnd: c(inverseGroundEnd, other.inverseGroundEnd),
      borderHairline: c(borderHairline, other.borderHairline),
      border: c(border, other.border),
      borderStrong: c(borderStrong, other.borderStrong),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      textTertiary: c(textTertiary, other.textTertiary),
      textDisabled: c(textDisabled, other.textDisabled),
      textOnInverse: c(textOnInverse, other.textOnInverse),
      textOnInverseMuted: c(textOnInverseMuted, other.textOnInverseMuted),
      accent: c(accent, other.accent),
      accentSoft: c(accentSoft, other.accentSoft),
      accentWash: c(accentWash, other.accentWash),
      success: c(success, other.success),
      successWash: c(successWash, other.successWash),
      danger: c(danger, other.danger),
      dangerWash: c(dangerWash, other.dangerWash),
      warning: c(warning, other.warning),
      warningWash: c(warningWash, other.warningWash),
      scrim: c(scrim, other.scrim),
      illustrationInk: c(illustrationInk, other.illustrationInk),
      shimmerBase: c(shimmerBase, other.shimmerBase),
      shimmerHighlight: c(shimmerHighlight, other.shimmerHighlight),
    );
  }
}
