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

  const InverseColors({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final base = context.colors;
    if (base.headerGround == base.surface) return child;

    final colors = base.onHeaderGround();
    return Theme(
      data: Theme.of(context).copyWith(
        extensions: <ThemeExtension<dynamic>>[
          colors,
          AppTextStyles.of(colors),
        ],
      ),
      child: child,
    );
  }
}

extension AppColorsInverse on AppColors {
  /// This palette as it reads on [headerGround].
  AppColors onHeaderGround() {
    Color mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;
    final ground = headerGround;
    final ink = textOnInverse;

    return copyWith(
      surface: ground,
      pageGround: ground,
      surfaceMuted: mix(ground, ink, 0.10),
      surfaceSelected: mix(ground, ink, 0.16),
      surfaceInverse: surface,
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
      illustrationInk: ink,
      shimmerBase: mix(ground, ink, 0.10),
      shimmerHighlight: mix(ground, ink, 0.18),
    );
  }
}
