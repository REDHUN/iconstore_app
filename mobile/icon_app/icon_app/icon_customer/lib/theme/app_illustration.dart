import 'package:flutter/painting.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'app_colors.dart';
import 'app_palette.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Carries the supplied illustrations onto whichever palette is live.
///
/// The artwork in `assets/onboarding/` was exported from Onyx & silver, so
/// its fills are the palette's own values. Repainting them at runtime is what
/// lets a second palette re-theme the drawings along with everything else —
/// without it, swapping the theme would leave four black-and-bronze pictures
/// sitting in the middle of a blue app, and re-exporting the SVGs by hand for
/// every palette is exactly the manual step the token system exists to
/// remove.
///
/// **Skin is not re-themed.** The character's face, hands and blush keep the
/// colours they were drawn in. They are not brand colours and they do not
/// belong to the palette; running them through a theme would turn a person
/// into a swatch. Anything the map does not recognise is likewise left alone,
/// so a future illustration cannot be silently recoloured by this file.
///
/// It lives in `lib/theme/` because it is the only place allowed to name a
/// raw colour, and because the values it matches on are the palette's.
/// ─────────────────────────────────────────────────────────────────────────────
class AppIllustrationColors extends ColorMapper {
  final AppColors colors;

  const AppIllustrationColors(this.colors);

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) {
    // The darks: the device bodies, the character's clothes, the ink
    // outlines. They are four steps of one colour in the artwork, so they are
    // reproduced as four steps away from the palette's own ink rather than as
    // four separate roles — otherwise a hoodie and its pocket become the same
    // flat shape under a palette whose greys sit differently.
    Color lift(double t) =>
        Color.lerp(colors.illustrationInk, colors.surface, t)!;

    return switch (color) {
      // The two blacks the artwork is drawn in. They are kept apart rather
      // than collapsed: the outlines and clothing take the ink reserved for
      // illustration, while the small solid marks — the stars, the bag — take
      // the same ink the type is set in, which is what makes them read as
      // part of the page rather than part of the picture.
      AppPalette.onyxSoft => colors.illustrationInk,
      AppPalette.onyx => colors.textPrimary,

      // Four steps of one colour: a hoodie, its pocket, its shadow. They are
      // reproduced as four steps away from the palette's ink rather than as
      // four roles of their own — a map that sent them all to one role would
      // leave the character a silhouette.
      AppPalette.darkPanel => lift(0.06),
      _ when color == const Color(0xFF1F2023) => lift(0.10),
      _ when color == const Color(0xFF26262B) => lift(0.14),
      _ when color == const Color(0xFF3A3A40) => lift(0.22),

      AppPalette.white => colors.surface,
      // The ground the character stands on, and the faint rings behind them.
      AppPalette.silver10 => colors.surfaceSelected,
      AppPalette.silver20 => colors.borderHairline,
      // Device outlines, and the dashed circle a step lighter than them.
      AppPalette.silver40 => colors.borderStrong,
      _ when color == const Color(0xFFC7C7CC) => Color.lerp(
        colors.borderStrong,
        colors.textDisabled,
        0.15,
      )!,
      AppPalette.greyOnInverse => colors.textOnInverseMuted,

      // The one metallic in the set: the spark marks, the screwdriver
      // handle, the tick on the shield. It takes the soft accent rather than
      // the accent itself, which is the tone the artwork was drawn in and the
      // one that holds up against a photograph.
      AppPalette.champagne => colors.accentSoft,

      // Skin, and anything this file has not been told about.
      _ => color,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppIllustrationColors && other.colors == colors;

  // flutter_svg caches a decoded picture against its mapper, so two mappers
  // that paint the same must compare and hash the same or the cache hands
  // back the previous palette's drawing. [AppColors] compares by identity,
  // which is what is wanted here: one theme instance lives for the life of
  // the app and hits the cache every frame, and switching palette produces a
  // new instance and so a fresh drawing.
  @override
  int get hashCode => colors.hashCode;
}
