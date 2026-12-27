import 'package:flutter/material.dart';

import 'colors/legacy_colors.dart';
import 'design.dart';

export 'colors/legacy_colors.dart';
export 'design.dart';

/// Legacy token names, now pointing at the one design system in `design.dart`.
///
/// The screens written before [IconPalette] existed reference these names in a
/// few hundred places. Rather than rewrite every call site, each member here
/// resolves to its counterpart in the new palette, so changing a brand colour
/// is still a one-line edit and the app can never drift back into having three
/// different greens.
///
/// New code should use [IconPalette], [IconType], [IconSpace] and
/// [IconRadius] directly. Nothing new should be added to this class.
class IconColors {
  const IconColors._();

  // ── Ink and accent ─────────────────────────────────────────────────────────
  /// Primary text. **Not** a surface colour: dark surfaces use
  /// [IconPalette.primary] so they carry the brand green.
  static const ink = IconPalette.textPrimary;

  /// A dark green panel, for avatars and image wells on a dark header.
  static const inkSoft = LegacyColors.primarySoftDark;

  static const lime = IconPalette.accent;

  // ── Surfaces ───────────────────────────────────────────────────────────────
  /// The neutral panel behind a product photo. Page grounds are pure white and
  /// come from `scaffoldBackgroundColor`, not from here.
  static const surface = IconPalette.imageBackground;
  static const surfaceDeep = LegacyColors.surfaceDeep;

  // ── Lines ──────────────────────────────────────────────────────────────────
  static const border = IconPalette.border;
  static const divider = IconPalette.divider;
  static const track = IconPalette.border;

  // ── Text ───────────────────────────────────────────────────────────────────
  static const body = IconPalette.textSecondary;
  static const muted = IconPalette.textSecondary;

  /// Secondary text sitting on the dark green brand surface.
  static const mutedOnDark = LegacyColors.mutedOnDark;

  // ── Status ─────────────────────────────────────────────────────────────────
  static const success = IconPalette.success;
  static const danger = IconPalette.error;

  // ── Brand surfaces ─────────────────────────────────────────────────────────
  // The store's old `storeOrange*` and `storeBar` tokens are gone rather than
  // remapped: nothing referenced them once the store moved to the green
  // system, and leaving the names behind only invites the orange back.
  static const storeBrand = IconPalette.primary;
  static const storeOnBrand = IconPalette.onPrimary;
  static const storeHeaderInk = IconPalette.primary;
  static const storeGround = IconPalette.background;
  static const storeCard = IconPalette.card;
  static const storePanel = IconPalette.imageBackground;
  static const storeInk = IconPalette.textPrimary;
  static const storeInkVariant = IconPalette.textSecondary;
  static const storeOutline = IconPalette.border;

  // ── Header / navigation ────────────────────────────────────────────────────
  static const headerSurface = IconPalette.background;
  static const headerTrack = IconPalette.fill;
  static const headerGreen = IconPalette.primary;
  static const headerInk = IconPalette.textPrimary;
  static const headerBorder = IconPalette.border;
  static const headerMuted = IconPalette.textSecondary;

  // ── Aliases older screens still use ───────────────────────────────────────
  static const accent = IconPalette.primary;
  static const accentSoft = IconPalette.accentSoft;
}

/// The brand token set used by the illustrations and the repair screens.
/// Also resolved from [IconPalette], for the same reason as [IconColors].
class IconBrand {
  const IconBrand._();

  static const primary = IconPalette.primary;
  static const accent = IconPalette.accent;
  static const secondary = IconPalette.accentSoft;
  static const background = IconPalette.background;
  static const text = IconPalette.textPrimary;
  static const border = IconPalette.border;
  static const white = LegacyColors.white;

  /// Supporting tones the illustrations use, exposed so UI can echo them.
  static const midGreen = LegacyColors.midGreen;

  /// Was a warm orange. Folded into the green system: the illustrations that
  /// used it now carry a mid green, so nothing in the app is orange.
  static const warm = midGreen;
  static const muted = IconPalette.textSecondary;

  // Dark-theme counterparts.
  static const darkBackground = IconPalette.darkBackground;
  static const darkSurface = IconPalette.darkCard;
  static const darkBorder = IconPalette.darkBorder;
  static const darkText = IconPalette.darkTextPrimary;
  static const darkMuted = IconPalette.darkTextSecondary;
}

// ─────────────────────────────────────────────────────────────────────────────
// Themes
// ─────────────────────────────────────────────────────────────────────────────

/// Shapes shared by both themes, so a card is the same card in either mode.
final _rField = RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(IconRadius.lg),
);
final _rSheet = RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(IconRadius.xxl),
);

OutlineInputBorder _fieldBorder(Color c, [double w = 1]) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(IconRadius.lg),
  borderSide: BorderSide(color: c, width: w),
);

/// Applies the iCON type scale to a Material text theme.
///
/// Sizes stay close to Material's so nothing jumps, but the family, weights
/// and tracking come from [IconType]. Nothing here hard-codes a text scale, so
/// the platform's text-size setting still applies.
TextTheme _textTheme(TextTheme base, Color primary, Color secondary) {
  final t = base.apply(
    fontFamily: IconType.fontFamily,
    bodyColor: primary,
    displayColor: primary,
  );
  return t.copyWith(
    headlineSmall: t.headlineSmall
        ?.merge(IconType.page)
        .copyWith(color: primary),
    titleLarge: t.titleLarge?.merge(IconType.section).copyWith(color: primary),
    titleMedium: t.titleMedium?.merge(IconType.title).copyWith(color: primary),
    titleSmall: t.titleSmall?.merge(IconType.label).copyWith(color: primary),
    bodyLarge: t.bodyLarge?.merge(IconType.body).copyWith(color: primary),
    bodyMedium: t.bodyMedium?.merge(IconType.body).copyWith(color: primary),
    bodySmall: t.bodySmall?.merge(IconType.caption).copyWith(color: secondary),
    labelLarge: t.labelLarge?.merge(IconType.button).copyWith(color: primary),
    labelMedium: t.labelMedium
        ?.merge(IconType.caption)
        .copyWith(color: secondary),
    labelSmall: t.labelSmall?.merge(IconType.badge).copyWith(color: secondary),
  );
}

/// The light theme: pure white everywhere, dark green primary, lime accent.
///
/// Every surface that Material might tint — scaffold, canvas, app bar, card,
/// dialog, bottom sheet, navigation bar, popup menu — is given an explicit
/// white and a transparent `surfaceTintColor`, so Material 3's elevation
/// overlay can never wash a white background with primary.
ThemeData buildTheme() {
  const p = IconPalette.primary;

  final scheme = const ColorScheme.light(
    primary: p,
    onPrimary: IconPalette.onPrimary,
    primaryContainer: IconPalette.primarySoft,
    onPrimaryContainer: p,
    secondary: IconPalette.accent,
    onSecondary: IconPalette.onAccent,
    secondaryContainer: IconPalette.accentSoft,
    onSecondaryContainer: p,
    surface: IconPalette.background,
    onSurface: IconPalette.textPrimary,
    surfaceContainerLowest: IconPalette.background,
    surfaceContainerLow: IconPalette.background,
    surfaceContainer: IconPalette.background,
    surfaceContainerHigh: IconPalette.background,
    surfaceContainerHighest: IconPalette.background,
    surfaceTint: LegacyColors.transparent,
    onSurfaceVariant: IconPalette.textSecondary,
    outline: IconPalette.border,
    outlineVariant: IconPalette.divider,
    error: IconPalette.error,
    onError: LegacyColors.white,
    errorContainer: IconPalette.errorSoft,
    onErrorContainer: IconPalette.error,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: IconType.fontFamily,
    scaffoldBackgroundColor: IconPalette.background,
    canvasColor: IconPalette.background,
    splashFactory: InkSparkle.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      },
    ),
  );

  return base.copyWith(
    extensions: const [IconDesign.light],
    textTheme: _textTheme(
      base.textTheme,
      IconPalette.textPrimary,
      IconPalette.textSecondary,
    ),
    primaryTextTheme: _textTheme(
      base.primaryTextTheme,
      LegacyColors.white,
      IconPalette.accent,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: IconPalette.background,
      foregroundColor: IconPalette.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      surfaceTintColor: LegacyColors.transparent,
      shadowColor: LegacyColors.transparent,
      iconTheme: IconThemeData(color: IconPalette.primary, size: IconSize.icon),
      actionsIconTheme: IconThemeData(
        color: IconPalette.primary,
        size: IconSize.icon,
      ),
      titleTextStyle: TextStyle(
        fontFamily: IconType.fontFamily,
        color: IconPalette.textPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
      ),
    ),
    cardTheme: CardThemeData(
      color: IconPalette.card,
      surfaceTintColor: LegacyColors.transparent,
      shadowColor: LegacyColors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(IconRadius.xl),
        side: const BorderSide(color: IconPalette.border),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: IconPalette.divider,
      thickness: 1,
      space: 1,
    ),
    iconTheme: const IconThemeData(
      color: IconPalette.primary,
      size: IconSize.icon,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: IconPalette.primary,
        foregroundColor: IconPalette.onPrimary,
        minimumSize: const Size.fromHeight(IconSize.control),
        disabledBackgroundColor: IconPalette.fill,
        disabledForegroundColor: IconPalette.textDisabled,
        elevation: 0,
        shape: _rField,
        padding: const EdgeInsets.symmetric(horizontal: IconSpace.xl),
        textStyle: IconType.button.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: IconPalette.primary,
        foregroundColor: IconPalette.onPrimary,
        minimumSize: const Size.fromHeight(IconSize.control),
        elevation: 0,
        shape: _rField,
        textStyle: IconType.button.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: IconPalette.primary,
        backgroundColor: IconPalette.card,
        minimumSize: const Size.fromHeight(IconSize.control),
        shape: _rField,
        side: const BorderSide(color: IconPalette.border),
        textStyle: IconType.button.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: IconPalette.primary,
        minimumSize: const Size(0, IconSize.controlSm),
        textStyle: IconType.button.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: IconPalette.card,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: IconSpace.lg,
        vertical: 14,
      ),
      hintStyle: IconType.body.copyWith(color: IconPalette.textSecondary),
      labelStyle: IconType.body.copyWith(color: IconPalette.textSecondary),
      floatingLabelStyle: IconType.caption.copyWith(color: IconPalette.primary),
      prefixIconColor: IconPalette.textSecondary,
      suffixIconColor: IconPalette.textSecondary,
      border: _fieldBorder(IconPalette.border),
      enabledBorder: _fieldBorder(IconPalette.border),
      focusedBorder: _fieldBorder(IconPalette.primary, 1.4),
      errorBorder: _fieldBorder(IconPalette.error),
      focusedErrorBorder: _fieldBorder(IconPalette.error, 1.4),
      disabledBorder: _fieldBorder(IconPalette.divider),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: IconPalette.card,
      selectedColor: IconPalette.primary,
      secondarySelectedColor: IconPalette.primary,
      surfaceTintColor: LegacyColors.transparent,
      checkmarkColor: IconPalette.accent,
      side: const BorderSide(color: IconPalette.border),
      shape: const StadiumBorder(),
      elevation: 0,
      pressElevation: 0,
      labelStyle: IconType.label.copyWith(color: IconPalette.textPrimary),
      secondaryLabelStyle: IconType.label.copyWith(color: LegacyColors.white),
      padding: const EdgeInsets.symmetric(
        horizontal: IconSpace.sm,
        vertical: IconSpace.sm,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? IconPalette.primary
              : IconPalette.card,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? LegacyColors.white
              : IconPalette.primary,
        ),
        iconColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? IconPalette.accent
              : IconPalette.primary,
        ),
        side: const WidgetStatePropertyAll(
          BorderSide(color: IconPalette.border),
        ),
        minimumSize: const WidgetStatePropertyAll(Size(0, IconSize.control)),
        textStyle: WidgetStatePropertyAll(IconType.label),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(IconRadius.md),
          ),
        ),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? IconPalette.primary
            : IconPalette.card,
      ),
      checkColor: const WidgetStatePropertyAll(IconPalette.accent),
      side: const BorderSide(color: IconPalette.border, width: 1.4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? IconPalette.primary
            : IconPalette.border,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? IconPalette.accent
            : LegacyColors.white,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? IconPalette.primary
            : IconPalette.fill,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(IconPalette.border),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: IconPalette.primary,
      inactiveTrackColor: IconPalette.border,
      thumbColor: IconPalette.primary,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: IconPalette.primary,
      linearTrackColor: IconPalette.border,
      circularTrackColor: IconPalette.border,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: IconPalette.primary,
      contentTextStyle: IconType.body.copyWith(color: LegacyColors.white),
      actionTextColor: IconPalette.accent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(IconRadius.md),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: IconPalette.card,
      surfaceTintColor: LegacyColors.transparent,
      elevation: 0,
      shape: _rSheet,
      titleTextStyle: IconType.title.copyWith(fontSize: 17),
      contentTextStyle: IconType.body,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: IconPalette.card,
      surfaceTintColor: LegacyColors.transparent,
      elevation: 0,
      modalElevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(IconRadius.xxl),
        ),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: IconPalette.card,
      surfaceTintColor: LegacyColors.transparent,
      elevation: 2,
      shadowColor: LegacyColors.shadowSubtle,
      shape: _rField,
      textStyle: IconType.body,
    ),
    menuTheme: const MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(IconPalette.card),
        surfaceTintColor: WidgetStatePropertyAll(LegacyColors.transparent),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: IconPalette.primary,
        borderRadius: BorderRadius.circular(IconRadius.sm),
      ),
      textStyle: IconType.caption.copyWith(color: LegacyColors.white),
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: IconPalette.primary,
      tileColor: LegacyColors.transparent,
      textColor: IconPalette.textPrimary,
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: IconPalette.primary,
      unselectedLabelColor: IconPalette.textSecondary,
      indicatorColor: IconPalette.primary,
      dividerColor: IconPalette.border,
      labelStyle: IconType.label,
      unselectedLabelStyle: IconType.label.copyWith(
        fontWeight: FontWeight.w500,
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: IconPalette.card,
      selectedItemColor: IconPalette.primary,
      unselectedItemColor: IconPalette.textSecondary,
      elevation: 0,
      type: BottomNavigationBarType.fixed,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: IconPalette.card,
      surfaceTintColor: LegacyColors.transparent,
      shadowColor: LegacyColors.transparent,
      indicatorColor: LegacyColors.transparent,
      elevation: 0,
      height: 62,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          size: IconSize.iconLg,
          color: s.contains(WidgetState.selected)
              ? IconPalette.primary
              : IconPalette.textSecondary,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => IconType.badge.copyWith(
          fontSize: 11.5,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w500,
          color: s.contains(WidgetState.selected)
              ? IconPalette.primary
              : IconPalette.textSecondary,
        ),
      ),
    ),
  );
}

/// The dark counterpart of [buildTheme].
///
/// Complete and usable, but **not yet switched on**: `main.dart` pins
/// `themeMode: ThemeMode.light`, because a handful of pre-design-system
/// screens still name light colours directly and would read as
/// half-converted. Flip the mode once those screens resolve their colours
/// from the scheme or from [IconDesign].
ThemeData buildDarkTheme() {
  final scheme = const ColorScheme.dark(
    primary: IconPalette.accent,
    onPrimary: IconPalette.primary,
    secondary: IconPalette.accent,
    onSecondary: IconPalette.primary,
    surface: IconPalette.darkCard,
    onSurface: IconPalette.darkTextPrimary,
    surfaceTint: LegacyColors.transparent,
    onSurfaceVariant: IconPalette.darkTextSecondary,
    outline: IconPalette.darkBorder,
    outlineVariant: IconPalette.darkBorder,
    error: IconPalette.error,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    fontFamily: IconType.fontFamily,
    scaffoldBackgroundColor: IconPalette.darkBackground,
    canvasColor: IconPalette.darkBackground,
    splashFactory: InkSparkle.splashFactory,
  );

  return base.copyWith(
    extensions: const [IconDesign.dark],
    textTheme: _textTheme(
      base.textTheme,
      IconPalette.darkTextPrimary,
      IconPalette.darkTextSecondary,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: IconPalette.darkBackground,
      foregroundColor: IconPalette.darkTextPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      surfaceTintColor: LegacyColors.transparent,
    ),
    cardTheme: CardThemeData(
      color: IconPalette.darkCard,
      surfaceTintColor: LegacyColors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(IconRadius.xl),
        side: const BorderSide(color: IconPalette.darkBorder),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: IconPalette.darkBorder,
      thickness: 1,
      space: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: IconPalette.accent,
        foregroundColor: IconPalette.primary,
        minimumSize: const Size.fromHeight(IconSize.control),
        elevation: 0,
        shape: _rField,
        textStyle: IconType.button.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: IconPalette.darkTextPrimary,
        backgroundColor: IconPalette.darkCard,
        minimumSize: const Size.fromHeight(IconSize.control),
        shape: _rField,
        side: const BorderSide(color: IconPalette.darkBorder),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: IconPalette.darkCard,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: IconSpace.lg,
        vertical: 14,
      ),
      hintStyle: const TextStyle(color: IconPalette.darkTextSecondary),
      labelStyle: const TextStyle(color: IconPalette.darkTextSecondary),
      border: _fieldBorder(IconPalette.darkBorder),
      enabledBorder: _fieldBorder(IconPalette.darkBorder),
      focusedBorder: _fieldBorder(IconPalette.accent, 1.4),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: IconPalette.accent,
      linearTrackColor: IconPalette.darkBorder,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: IconPalette.darkCard,
      contentTextStyle: const TextStyle(color: IconPalette.darkTextPrimary),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(IconRadius.md),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: IconPalette.darkCard,
      surfaceTintColor: LegacyColors.transparent,
      shape: _rSheet,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: IconPalette.darkCard,
      surfaceTintColor: LegacyColors.transparent,
      elevation: 0,
    ),
    cardColor: IconPalette.darkCard,
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: IconPalette.darkCard,
      surfaceTintColor: LegacyColors.transparent,
      indicatorColor: LegacyColors.transparent,
      elevation: 0,
      height: 62,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          size: IconSize.iconLg,
          color: s.contains(WidgetState.selected)
              ? IconPalette.accent
              : IconPalette.darkTextSecondary,
        ),
      ),
    ),
  );
}
