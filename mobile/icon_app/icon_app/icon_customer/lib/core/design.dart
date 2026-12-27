import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/app_theme_colors.dart';
import '../theme/app_typography.dart';
import 'colors/legacy_colors.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// iCON design system — colour aliases delegated to [LegacyColors], plus type,
/// spacing, radius and elevation.
/// ─────────────────────────────────────────────────────────────────────────────

/// The iCON palette under its old names. Navy and orange on pure white.
class IconPalette {
  const IconPalette._();

  // ── Brand ──────────────────────────────────────────────────────────────────
  static const primary = LegacyColors.primary;
  static const primaryDeep = LegacyColors.primaryDeep;
  static const primarySoft = LegacyColors.primarySoft;
  static const accent = LegacyColors.accent;
  static const accentSoft = LegacyColors.accentSoft;

  // ── Surfaces ───────────────────────────────────────────────────────────────
  static const background = LegacyColors.background;
  static const card = LegacyColors.card;
  static const imageBackground = LegacyColors.imageBackground;
  static const fill = LegacyColors.fill;

  // ── Content ────────────────────────────────────────────────────────────────
  static const textPrimary = LegacyColors.textPrimary;
  static const textSecondary = LegacyColors.textSecondary;
  static const textDisabled = LegacyColors.textDisabled;
  static const onPrimary = LegacyColors.onPrimary;
  static const onAccent = LegacyColors.onAccent;

  // ── Lines ──────────────────────────────────────────────────────────────────
  static const border = LegacyColors.border;
  static const divider = LegacyColors.divider;

  // ── Status ─────────────────────────────────────────────────────────────────
  static const success = LegacyColors.success;
  static const successSoft = LegacyColors.successSoft;
  static const error = LegacyColors.error;
  static const errorSoft = LegacyColors.errorSoft;
  static const warning = LegacyColors.warning;
  static const warningSoft = LegacyColors.warningSoft;

  // ── Dark mode ──────────────────────────────────────────────────────────────
  static const darkBackground = LegacyColors.darkBackground;
  static const darkCard = LegacyColors.darkCard;
  static const darkImageBackground = LegacyColors.darkImageBackground;
  static const darkBorder = LegacyColors.darkBorder;
  static const darkTextPrimary = LegacyColors.darkTextPrimary;
  static const darkTextSecondary = LegacyColors.darkTextSecondary;
}

/// The 4 dp spacing scale. Every gap in the app is one of these.
class IconSpace {
  const IconSpace._();

  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;

  /// Horizontal padding of every screen.
  static const screen = AppSpacing.page;

  /// Vertical gap between two top-level sections.
  static const section = 24.0;

  /// Gap between a section heading and its content.
  static const heading = 12.0;

  /// Gap between cards in the product grid.
  static const grid = 12.0;

  static const screenH = EdgeInsets.symmetric(horizontal: screen);

  /// The padding of a scrolling screen body: the screen gutter either side, a
  /// small lead-in under the header, and enough tail for the last card to
  /// clear a bottom bar.
  ///
  /// Before this existed, every form screen wrote its own
  /// `fromLTRB(20, 12, 20, 24)`, which put the account, profile and checkout
  /// forms on a 20dp gutter while every list and grid in the app sat on 16 —
  /// a 4dp mismatch that is invisible on one screen and obvious when you
  /// navigate between two.
  static const listPad = EdgeInsets.fromLTRB(screen, md, screen, xxl);
}

/// Corner radii. Cards and fields are 14–16; pills are stadium-shaped.
class IconRadius {
  const IconRadius._();

  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 14.0;
  static const xl = 16.0;
  static const xxl = 20.0;

  /// Hero surfaces: the banner carousel, the flash-sale card, promo panels.
  static const hero = 24.0;
  static const pill = 999.0;

  static final card = BorderRadius.circular(xl);
  static final heroCard = BorderRadius.circular(hero);
  static final panel = BorderRadius.circular(md);
  static final field = BorderRadius.circular(lg);
  static final stadium = BorderRadius.circular(pill);
}

/// Standard component heights, so controls line up across screens.
class IconSize {
  const IconSize._();

  /// Search field, segmented switcher, primary button.
  static const control = 48.0;

  /// Compact button, chip, icon button inside a header.
  static const controlSm = 40.0;

  /// Header icon buttons.
  static const iconButton = 40.0;

  /// The smallest a tappable area may be, whatever it looks like.
  ///
  /// 48dp is Android's floor (Material) and clears iOS's 44pt, so one number
  /// serves both. This is the *hit* area, not the paint: a 36px pill or a 24px
  /// checkbox is fine as long as what accepts the tap is this big. Material's
  /// own buttons already pad themselves to 48 — this constant is for the places
  /// that use a bare [InkWell] or [GestureDetector] and so get no padding.
  static const minTap = 48.0;

  static const iconSm = 16.0;
  static const icon = 20.0;
  static const iconLg = 24.0;

  /// The square image area at the top of a product card.
  static const productImage = 136.0;

  /// A product card's total height in the two-column grid.
  static const productCard = 312.0;
}

/// The type scale. One family, six roles, no ad-hoc sizes.
///
/// Sizes are in logical pixels and scale with the platform text-size setting;
/// nothing here fixes a `textScaler`, so accessibility scaling works.
class IconType {
  const IconType._();

  /// Bundled in `assets/fonts` (Inter 4.1, OFL). Change this one constant to
  /// move the whole app to another family.
  static const fontFamily = 'Inter';

  /// 22–24 sp semibold. Screen titles, in the heading face.
  static const page = TextStyle(
    fontFamily: AppTextStyles.displayFamily,
    fontFamilyFallback: AppTextStyles.fallback,
    fontSize: 23,
    fontWeight: FontWeight.w600,
    height: 1.22,
    letterSpacing: -0.5,
    color: IconPalette.textPrimary,
  );

  /// 20–22 sp semibold. "Best deals today", in the heading face.
  static const section = TextStyle(
    fontFamily: AppTextStyles.displayFamily,
    fontFamilyFallback: AppTextStyles.fallback,
    fontSize: 20.5,
    fontWeight: FontWeight.w600,
    height: 1.24,
    letterSpacing: -0.45,
    color: IconPalette.textPrimary,
  );

  /// 15–16 sp semibold. Card and row titles that are not products.
  static const title = TextStyle(
    fontSize: 15.5,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: -0.2,
    color: IconPalette.textPrimary,
  );

  /// 14–15 sp semibold, two lines max. Product names.
  static const product = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: -0.1,
    color: IconPalette.textPrimary,
  );

  /// 18–20 sp bold. The selling price.
  static const price = TextStyle(
    fontSize: 18.5,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.4,
    color: IconPalette.textPrimary,
  );

  /// The struck-through original price.
  static const priceWas = TextStyle(
    fontSize: 12.0,
    fontWeight: FontWeight.w400,
    height: 1.2,
    color: IconPalette.textSecondary,
    decoration: TextDecoration.lineThrough,
    decorationColor: IconPalette.textSecondary,
  );

  /// 14 sp. Running text.
  static const body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.42,
    color: IconPalette.textPrimary,
  );

  /// 12–13 sp. Metadata, captions, hints.
  static const caption = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    height: 1.35,
    color: IconPalette.textSecondary,
  );

  /// 11.5 sp. Dense metadata, where [caption] at 12.5 would wrap: the footnote
  /// under a product name, a tile's subtitle, a trust-strip label.
  ///
  /// This exists because six call sites were each writing
  /// `caption.copyWith(fontSize: 11.5)`. A size used that often is a role, and
  /// a role belongs here where it can be changed once.
  static const captionSm = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w400,
    height: 1.3,
    color: IconPalette.textSecondary,
  );

  /// 11–12 sp semibold. Badges and pills.
  ///
  /// 11 is the floor for anything a shopper has to *read*. A count badge —
  /// "3", "99+" inside a 17dp pill — is a numeral rather than a label and sets
  /// its own smaller size at the call site.
  static const badge = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0.1,
  );

  /// 14 sp medium. Button labels.
  static const button = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.2,
    letterSpacing: -0.1,
  );

  /// 13 sp semibold. "View all" section action links.
  static const viewAll = TextStyle(
    fontSize: 13.0,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: -0.1,
    color: IconPalette.primary,
  );

  /// 14 sp semibold. Emphasised labels inside controls.
  static const label = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: -0.1,
    color: IconPalette.textPrimary,
  );
}

/// [IconType] in the colours the app wears now. The styles themselves are
/// constants, so their colours are the app's own navy whatever the shop chose
/// in Odoo; a page asks for `context.iconType.body` instead.
///
/// Badges and buttons have no colour of their own: use [IconType.badge] and
/// [IconType.button].
class IconTypeColors {
  final AppColors _colors;
  const IconTypeColors(this._colors);

  TextStyle get page => IconType.page.copyWith(color: _colors.textPrimary);
  TextStyle get section =>
      IconType.section.copyWith(color: _colors.textPrimary);
  TextStyle get title => IconType.title.copyWith(color: _colors.textPrimary);
  TextStyle get product =>
      IconType.product.copyWith(color: _colors.textPrimary);
  TextStyle get price => IconType.price.copyWith(color: _colors.textPrimary);
  TextStyle get priceWas => IconType.priceWas.copyWith(
    color: _colors.textSecondary,
    decorationColor: _colors.textSecondary,
  );
  TextStyle get body => IconType.body.copyWith(color: _colors.textPrimary);
  TextStyle get caption =>
      IconType.caption.copyWith(color: _colors.textSecondary);
  TextStyle get captionSm =>
      IconType.captionSm.copyWith(color: _colors.textSecondary);
  TextStyle get viewAll => IconType.viewAll.copyWith(color: _colors.mainInk);
  TextStyle get label => IconType.label.copyWith(color: _colors.textPrimary);
}

extension IconTypeContext on BuildContext {
  IconTypeColors get iconType => IconTypeColors(colors);
}

/// The design system as a [ThemeExtension], so a widget can reach the tokens
/// through `Theme.of(context)` and a future dark mode can hand it different
/// values without touching call sites.
@immutable
class IconDesign extends ThemeExtension<IconDesign> {
  final Color primary;

  /// Content drawn on top of [primary]. Not always white: in dark mode the
  /// primary surface is lime, so anything on it has to go dark green.
  final Color onPrimary;

  final Color accent;
  final Color background;
  final Color card;
  final Color imageBackground;
  final Color fill;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color divider;
  final Color success;
  final Color error;

  const IconDesign({
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.background,
    required this.card,
    required this.imageBackground,
    required this.fill,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.divider,
    required this.success,
    required this.error,
  });

  static const light = IconDesign(
    primary: IconPalette.primary,
    onPrimary: IconPalette.onPrimary,
    accent: IconPalette.accent,
    background: IconPalette.background,
    card: IconPalette.card,
    imageBackground: IconPalette.imageBackground,
    fill: IconPalette.fill,
    textPrimary: IconPalette.textPrimary,
    textSecondary: IconPalette.textSecondary,
    border: IconPalette.border,
    divider: IconPalette.divider,
    success: IconPalette.success,
    error: IconPalette.error,
  );

  static const dark = IconDesign(
    primary: IconPalette.accent,
    onPrimary: IconPalette.onAccent,
    accent: IconPalette.accent,
    background: IconPalette.darkBackground,
    card: IconPalette.darkCard,
    imageBackground: IconPalette.darkImageBackground,
    fill: IconPalette.darkCard,
    textPrimary: IconPalette.darkTextPrimary,
    textSecondary: IconPalette.darkTextSecondary,
    border: IconPalette.darkBorder,
    divider: IconPalette.darkBorder,
    success: IconPalette.success,
    error: IconPalette.error,
  );

  /// These names filled from the colours the app wears now, so a widget still
  /// written against them follows the theme like the rest.
  static IconDesign of(BuildContext context) {
    final colors = context.colors;
    return IconDesign(
      primary: colors.actionPrimary,
      onPrimary: colors.onActionPrimary,
      accent: colors.accent,
      background: colors.pageGround,
      card: colors.surface,
      imageBackground: colors.surfaceMuted,
      fill: colors.surfaceMuted,
      textPrimary: colors.textPrimary,
      textSecondary: colors.textSecondary,
      border: colors.borderHairline,
      divider: colors.borderHairline,
      success: colors.success,
      error: colors.danger,
    );
  }

  @override
  IconDesign copyWith({
    Color? primary,
    Color? onPrimary,
    Color? accent,
    Color? background,
    Color? card,
    Color? imageBackground,
    Color? fill,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    Color? divider,
    Color? success,
    Color? error,
  }) {
    return IconDesign(
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      accent: accent ?? this.accent,
      background: background ?? this.background,
      card: card ?? this.card,
      imageBackground: imageBackground ?? this.imageBackground,
      fill: fill ?? this.fill,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      success: success ?? this.success,
      error: error ?? this.error,
    );
  }

  @override
  IconDesign lerp(IconDesign? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return IconDesign(
      primary: c(primary, other.primary),
      onPrimary: c(onPrimary, other.onPrimary),
      accent: c(accent, other.accent),
      background: c(background, other.background),
      card: c(card, other.card),
      imageBackground: c(imageBackground, other.imageBackground),
      fill: c(fill, other.fill),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      border: c(border, other.border),
      divider: c(divider, other.divider),
      success: c(success, other.success),
      error: c(error, other.error),
    );
  }
}
