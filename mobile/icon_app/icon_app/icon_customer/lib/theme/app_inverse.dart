import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_palette.dart';
import 'app_theme.dart';
import 'app_typography.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Re-roles the palette for a subtree drawn on [AppColors.headerGround].
///
/// Midnight navy puts the masthead — the service switcher and the app header —
/// on a deep navy block. Everything in that block still asks for the same
/// roles it asks for on white (`textPrimary`, `actionPrimary`, `border`), so
/// rather than teaching each widget about a dark ground, this swaps what those
/// roles *resolve to* for the subtree: the ground becomes navy, primary text
/// becomes white, and a primary action becomes a white pill with navy on it —
/// which is exactly the sliding pill the concept shows.
///
/// Every value here is derived from the palette's own roles, so a palette whose
/// [AppColors.headerGround] is white (Onyx, Cobalt, Cerulean) comes through
/// this unchanged and keeps its white chrome.
/// ─────────────────────────────────────────────────────────────────────────────
class InverseColors extends StatelessWidget {
  final Widget child;

  /// The dark block this subtree is drawn on, when it is not the page's own
  /// header.
  ///
  /// Left out, the ground is [AppColors.headerGround], and a palette with white
  /// chrome is passed through untouched. The product stage and the exchange
  /// header are dark in *every* palette, so they name their ground and are
  /// always re-roled — otherwise their text would be black on black in Onyx.
  final Color? ground;

  const InverseColors({super.key, required this.child, this.ground});

  @override
  Widget build(BuildContext context) {
    final base = context.colors;
    final ground = this.ground ?? base.headerGround;
    if (ground == base.surface) return child;

    final colors = base.onInverseGround(ground);
    return Theme(
      data: Theme.of(context).copyWith(
        extensions: <ThemeExtension<dynamic>>[colors, AppTextStyles.of(colors)],
      ),
      child: child,
    );
  }
}

extension AppColorsInverse on AppColors {
  /// This palette as it reads on [headerGround].
  AppColors onHeaderGround() => onInverseGround(headerGround);

  /// This palette as it reads on [ground], one of its dark blocks.
  AppColors onInverseGround(Color ground) {
    Color mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;
    final ink = textOnInverse;

    return copyWith(
      surface: ground,
      pageGround: ground,
      surfaceMuted: mix(ground, ink, 0.10),
      surfaceSelected: mix(ground, ink, 0.16),
      surfaceInverse: surface,
      inverseGroundEnd: surface,
      borderHairline: AppPalette.transparent,
      // A faint lift of the ground, not a line: it is what gives the bell and
      // cart circles, and the switcher track, an edge on navy. Transparent
      // left them as floating glyphs with nothing to say where the target was.
      border: mix(ground, ink, 0.16),
      borderStrong: mix(ground, ink, 0.30),
      textPrimary: ink,
      textSecondary: textOnInverseMuted,
      textTertiary: textOnInverseMuted,
      textDisabled: mix(textOnInverseMuted, ground, 0.40),
      textOnInverse: textPrimary,
      textOnInverseMuted: textSecondary,
      // A primary action on navy is a white pill with navy on it.
      actionPrimary: surface,
      actionPrimaryPressed: mix(surface, ground, 0.12),
      onActionPrimary: ground,
      // The accent that reads on white is too dark on navy, which is what
      // [AppColors.accentSoft] exists for: it is the same brand colour, picked
      // to clear AA on the inverse ground.
      accent: accentSoft,
      accentSoft: accent,
      accentWash: mix(ground, accentSoft, 0.18),
      // The red of the saved heart, lifted until it can be seen on navy.
      danger: mix(danger, ink, 0.45),
      illustrationInk: ink,
      shimmerBase: mix(ground, ink, 0.10),
      shimmerHighlight: mix(ground, ink, 0.18),
    );
  }
}
