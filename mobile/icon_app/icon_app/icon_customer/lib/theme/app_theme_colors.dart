import 'package:flutter/widgets.dart';

import 'app_colors.dart';
import 'app_palette.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The app's colours, worked out from the four the shop chooses in Odoo under
/// App Theme.
///
/// Four, because that is what one person can choose well. The rest of
/// [AppColors] are steps of the same colours, and the steps below are the ones
/// the app's own navy already takes, so a theme in another colour has the same
/// weight. Each is then moved, if it has to be, until words on it can be read:
/// a yellow main colour gives dark words on its buttons and a dark olive block.
///
/// A colour left as the app's own keeps the app's own steps exactly. With all
/// four, this is [AppPalette.midnightNavyTangerineLight] itself.
///
/// The green of savings, the red of errors and the amber of cautions are not
/// the shop's to choose: they say something.
/// ─────────────────────────────────────────────────────────────────────────────
abstract final class AppThemeColors {
  static const own = AppPalette.midnightNavyTangerineLight;

  /// What words need against what is behind them (WCAG AA).
  static const _words = 4.5;

  /// The dark blocks carry quieter words as well, so they stand further off.
  static const _block = 7.0;

  /// The lightest page ground the app's white cards and grey words are for.
  /// Odoo refuses a darker one with the same number.
  static const minPageLight = 0.70;

  /// Null when the colours cannot be drawn with: a dark page, which the app has
  /// no style for, or words nobody could read. The app's own look is then right.
  static AppColors? of({
    required Color main,
    required Color accent,
    required Color page,
    required Color text,
  }) {
    if (page.computeLuminance() < minPageLight || contrast(text, page) < 3) {
      return null;
    }
    final ownMain = main == own.actionPrimary;
    final ownPage = page == own.pageGround;
    var colors = own;

    if (!ownMain) {
      final block = _until(main, _black, 0.22, on: _white, min: _block);
      colors = colors.copyWith(
        actionPrimary: main,
        actionPrimaryPressed: _mix(main, _black, 0.26),
        onActionPrimary: wordsOn(main, text),
        headerGround: block,
        surfaceInverse: block,
        inverseGroundEnd: _mix(block, _black, 0.38),
        textOnInverseMuted: _until(
          _mix(_white, block, 0.25),
          _white,
          0,
          on: block,
          min: _words,
        ),
        illustrationInk: block,
      );
    }
    if (!ownMain || !ownPage) {
      // From a dark enough shade: lines of a pale yellow would not be seen.
      final line = _until(main, _black, 0, on: _white, min: _block);
      Color tint(double t) => _mix(page, line, t);
      colors = colors.copyWith(
        pageGround: page,
        surfaceMuted: tint(0.04),
        surfaceSelected: tint(0.07),
        borderHairline: tint(0.11),
        border: tint(0.17),
        borderStrong: tint(0.29),
        shimmerBase: tint(0.11),
        shimmerHighlight: tint(0.03),
      );
    }
    if (text != own.textPrimary || !ownPage) {
      // The quieter greys, as far from the text colour as they can be and still
      // be read. The last is below that on purpose: see [AppColors.textDisabled].
      Color grey(double t) =>
          _until(_mix(text, _white, t), text, 0, on: page, min: _words);
      colors = colors.copyWith(
        textPrimary: text,
        textSecondary: grey(0.25),
        textTertiary: grey(0.35),
        textDisabled: _mix(text, _white, 0.50),
      );
    }
    if (accent != own.accent || !ownMain) {
      colors = colors.copyWith(
        accent: accent,
        // On the dark blocks, where the accent itself is too dark to read.
        accentSoft: _until(
          accent,
          _white,
          0,
          on: colors.surfaceInverse,
          min: _words,
        ),
        accentWash: accent == own.accent
            ? own.accentWash
            : _mix(_white, accent, 0.08),
      );
    }
    return colors;
  }

  static const _white = AppPalette.white;
  static const _black = AppPalette.black;

  static Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;

  /// [from] moved towards [to] by at least [least], and on from there until it
  /// stands off [on] by [min].
  static Color _until(
    Color from,
    Color to,
    double least, {
    required Color on,
    required double min,
  }) {
    for (var t = least; t < 1; t += 0.04) {
      final color = _mix(from, to, t);
      if (contrast(color, on) >= min) return color;
    }
    return to;
  }

  /// White, unless it could not be read on [ground] and [ink] is better.
  static Color wordsOn(Color ground, Color ink) {
    final white = contrast(_white, ground);
    return white >= _words || white >= contrast(ink, ground) ? _white : ink;
  }

  static double contrast(Color a, Color b) {
    final x = a.computeLuminance();
    final y = b.computeLuminance();
    return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
  }
}

/// Shades for what is drawn on a filled block rather than on the page. In the
/// app's own colours each is the plain role; they only step in when a theme
/// brings, say, a yellow that white words cannot be read on.
extension AppColorsOnBlocks on AppColors {
  /// A card filled with the main colour that carries quiet words as well: the
  /// name on the Account page, the top of Repair. A main colour too pale for
  /// those gives the dark block instead.
  Color get mainBlock =>
      AppThemeColors.contrast(textOnInverseMuted, actionPrimary) >= 4.5
      ? actionPrimary
      : surfaceInverse;

  /// A disc or a tile drawn on a [mainBlock], a step darker than it.
  Color get blockWell =>
      mainBlock == surfaceInverse ? inverseGroundEnd : surfaceInverse;

  /// The main colour as a line, an icon or a link on the page. One too pale to
  /// be read there, a yellow, gives the dark block's shade instead.
  Color get mainInk => AppThemeColors.contrast(actionPrimary, pageGround) >= 4.5
      ? actionPrimary
      : surfaceInverse;

  /// Whether the app wears its own colours, whose marks are where they were
  /// drawn. The rules below are for a theme from Odoo.
  bool get _asDrawn =>
      actionPrimary == AppThemeColors.own.actionPrimary &&
      accent == AppThemeColors.own.accent &&
      textPrimary == AppThemeColors.own.textPrimary;

  /// The text colour on [ground], a pill of the accent, where it can be read.
  Color inkOn(Color ground) =>
      _asDrawn || AppThemeColors.contrast(textPrimary, ground) >= 4.5
      ? textPrimary
      : wordsOn(ground);

  /// Words on [ground]: white where that can be read, the text colour if not.
  Color wordsOn(Color ground) => AppThemeColors.wordsOn(ground, textPrimary);

  /// A small mark on [ground], a tick or an icon: the accent, or the nearest
  /// colour that can be seen there.
  Color markOn(Color ground) {
    if (_asDrawn) return accent;
    for (final color in [accent, accentSoft]) {
      if (AppThemeColors.contrast(color, ground) >= 3) return color;
    }
    return wordsOn(ground);
  }

  /// The main colour drawn on [ground], a tick on a disc of the accent, unless
  /// the two are too close.
  Color mainOn(Color ground) =>
      _asDrawn || AppThemeColors.contrast(actionPrimary, ground) >= 3
      ? actionPrimary
      : wordsOn(ground);
}
