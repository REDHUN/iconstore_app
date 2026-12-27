import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_motion.dart';
import 'app_palette.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Builds the one [ThemeData] the app runs on, from a palette.
///
/// Everything Material can be told centrally is told here — button shapes,
/// input borders, chip styling, sheet radius, nav bar — so a screen that uses a
/// stock widget already looks right without dressing it at the call site.
///
/// No drop shadows anywhere: every `elevation` below is 0 and separation comes
/// from [AppColors.borderHairline] and space.
/// ─────────────────────────────────────────────────────────────────────────────
ThemeData buildAppTheme([
  AppColors colors = AppPalette.midnightNavyTangerineLight,
]) {
  final text = AppTextStyles.of(colors);
  final isLight = colors.brightness == AppBrightness.light;

  final scheme =
      ColorScheme(
        brightness: isLight ? Brightness.light : Brightness.dark,
        primary: colors.actionPrimary,
        onPrimary: colors.onActionPrimary,
        secondary: colors.accent,
        onSecondary: colors.onActionPrimary,
        error: colors.danger,
        onError: colors.onActionPrimary,
        surface: colors.surface,
        onSurface: colors.textPrimary,
      ).copyWith(
        surfaceContainerHighest: colors.surfaceMuted,
        outline: colors.border,
        outlineVariant: colors.borderHairline,
        scrim: colors.scrim,
      );

  OutlineInputBorder field(Color c, [double w = AppSize.hairline]) =>
      OutlineInputBorder(
        borderRadius: AppRadius.buttonR,
        borderSide: BorderSide(color: c, width: w),
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: AppTextStyles.textFamily,
    fontFamilyFallback: AppTextStyles.fallback,
    scaffoldBackgroundColor: colors.pageGround,
    canvasColor: colors.pageGround,
    splashFactory: InkSparkle.splashFactory,

    extensions: <ThemeExtension<dynamic>>[colors, text],

    textTheme: TextTheme(
      displayLarge: text.displayHero,
      displayMedium: text.display,
      headlineLarge: text.title,
      headlineMedium: text.titleSmall,
      headlineSmall: text.section,
      titleLarge: text.section,
      titleMedium: text.label,
      titleSmall: text.caption,
      bodyLarge: text.body,
      bodyMedium: text.bodySmall,
      bodySmall: text.caption,
      labelLarge: text.button,
      labelMedium: text.buttonSmall,
      labelSmall: text.eyebrow,
    ),

    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      foregroundColor: colors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleSmall,
      iconTheme: IconThemeData(color: colors.textPrimary, size: AppSize.iconLg),
      systemOverlayStyle: isLight
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
    ),

    cardTheme: CardThemeData(
      color: colors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.cardR,
        side: BorderSide(color: colors.borderHairline),
      ),
    ),

    dividerTheme: DividerThemeData(
      color: colors.borderHairline,
      thickness: AppSize.hairline,
      space: AppSize.hairline,
    ),

    iconTheme: IconThemeData(color: colors.textPrimary, size: AppSize.icon),

    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.disabled)) return colors.surfaceSelected;
          if (s.contains(WidgetState.pressed)) {
            return colors.actionPrimaryPressed;
          }
          return colors.actionPrimary;
        }),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled)
              ? colors.textDisabled
              : colors.onActionPrimary,
        ),
        textStyle: WidgetStatePropertyAll(text.button),
        minimumSize: const WidgetStatePropertyAll(
          Size.fromHeight(AppSize.button),
        ),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: AppRadius.buttonR),
        ),
        elevation: const WidgetStatePropertyAll(0),
        shadowColor: const WidgetStatePropertyAll(Colors.transparent),
        splashFactory: InkSparkle.splashFactory,
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled)
              ? colors.textDisabled
              : colors.textPrimary,
        ),
        backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
        side: WidgetStateProperty.resolveWith(
          (s) => BorderSide(
            color: s.contains(WidgetState.disabled)
                ? colors.borderHairline
                : colors.border,
            width: AppSize.hairline,
          ),
        ),
        textStyle: WidgetStatePropertyAll(text.button),
        minimumSize: const WidgetStatePropertyAll(
          Size.fromHeight(AppSize.button),
        ),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: AppRadius.buttonR),
        ),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStatePropertyAll(colors.textPrimary),
        textStyle: WidgetStatePropertyAll(text.buttonSmall),
        minimumSize: const WidgetStatePropertyAll(Size(0, AppSize.minTapText)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: AppSpacing.s8),
        ),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: AppRadius.smallR),
        ),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: AppSpacing.s12,
      ),
      hintStyle: text.body.copyWith(color: colors.textTertiary),
      labelStyle: text.bodySmall,
      helperStyle: text.caption,
      errorStyle: text.caption.copyWith(color: colors.danger),
      prefixIconColor: colors.textTertiary,
      suffixIconColor: colors.textTertiary,
      border: field(colors.border),
      enabledBorder: field(colors.border),
      focusedBorder: field(colors.actionPrimary, 1.5),
      disabledBorder: field(colors.borderHairline),
      errorBorder: field(colors.danger),
      focusedErrorBorder: field(colors.danger, 1.5),
    ),

    chipTheme: ChipThemeData(
      backgroundColor: colors.surface,
      selectedColor: colors.actionPrimary,
      disabledColor: colors.surfaceMuted,
      labelStyle: text.buttonSmall,
      secondaryLabelStyle: text.buttonSmall.copyWith(
        color: colors.onActionPrimary,
      ),
      side: BorderSide(color: colors.border, width: AppSize.hairline),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.chipR),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s12,
        vertical: AppSpacing.s8,
      ),
      showCheckmark: false,
      elevation: 0,
      pressElevation: 0,
    ),

    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: colors.surface,
      elevation: 0,
      modalElevation: 0,
      showDragHandle: true,
      dragHandleColor: colors.borderStrong,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheetR),
      clipBehavior: Clip.antiAlias,
    ),

    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: colors.surfaceSelected,
      indicatorShape: const RoundedRectangleBorder(
        borderRadius: AppRadius.chipR,
      ),
      elevation: 0,
      height: 64,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? text.caption.copyWith(color: colors.textPrimary)
            : text.caption,
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          size: AppSize.iconLg,
          color: s.contains(WidgetState.selected)
              ? colors.textPrimary
              : colors.textTertiary,
        ),
      ),
    ),

    tabBarTheme: TabBarThemeData(
      labelColor: colors.textPrimary,
      unselectedLabelColor: colors.textTertiary,
      labelStyle: text.buttonSmall,
      unselectedLabelStyle: text.buttonSmall,
      indicatorColor: colors.actionPrimary,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: colors.borderHairline,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    ),

    snackBarTheme: SnackBarThemeData(
      backgroundColor: colors.surfaceInverse,
      contentTextStyle: text.bodySmall.copyWith(color: colors.textOnInverse),
      actionTextColor: colors.accentSoft,
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonR),
      insetPadding: const EdgeInsets.all(AppSpacing.s16),
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleTextStyle: text.titleSmall,
      contentTextStyle: text.body,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.panelR),
    ),

    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: colors.actionPrimary,
      linearTrackColor: colors.surfaceMuted,
      circularTrackColor: colors.surfaceMuted,
    ),

    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? colors.actionPrimary
            : colors.borderStrong,
      ),
    ),

    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? colors.onActionPrimary
            : colors.surface,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? colors.actionPrimary
            : colors.surfaceMuted,
      ),
      trackOutlineColor: WidgetStatePropertyAll(colors.border),
    ),

    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}

/// ─────────────────────────────────────────────────────────────────────────────
/// Holds the live palette and lets a debug build cycle through
/// [AppPalette.all].
///
/// This exists to prove the token layer: if switching to Cobalt leaves one
/// screen looking wrong, that screen is still reading a value it should be
/// reading as a role. It is a debug affordance only — release builds never
/// reach [cycle], they run on the first: the colours the shop has chosen in
/// Odoo, or [AppPalette.midnightNavyTangerineLight] when it has chosen none.
/// ─────────────────────────────────────────────────────────────────────────────
/// What [AppThemeScope.of] hands back: the live palette, and a way to move to
/// the next one.
abstract interface class AppPaletteSwitch {
  /// The palette the app is currently drawn in.
  AppPaletteOption get palette;

  /// Moves to the next palette in [AppPalette.all]. Debug builds only; in a
  /// release build this does nothing.
  void cycle();
}

class AppThemeScope extends StatefulWidget {
  final Widget Function(BuildContext context, ThemeData theme) builder;

  /// The shop's own colours. Null, or null in it, is the app's.
  final ValueListenable<AppColors?>? chosen;

  const AppThemeScope({super.key, required this.builder, this.chosen});

  static AppPaletteSwitch of(BuildContext context) {
    final s = context.findAncestorStateOfType<_AppThemeScopeState>();
    assert(s != null, 'No AppThemeScope above this widget.');
    return s!;
  }

  @override
  State<AppThemeScope> createState() => _AppThemeScopeState();
}

class _AppThemeScopeState extends State<AppThemeScope>
    implements AppPaletteSwitch {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    widget.chosen?.addListener(_rebuild);
  }

  @override
  void didUpdateWidget(AppThemeScope old) {
    super.didUpdateWidget(old);
    if (old.chosen == widget.chosen) return;
    old.chosen?.removeListener(_rebuild);
    widget.chosen?.addListener(_rebuild);
  }

  @override
  void dispose() {
    widget.chosen?.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() => setState(() {});

  @override
  AppPaletteOption get palette {
    final chosen = widget.chosen?.value;
    return _index == 0 && chosen != null
        ? AppPaletteOption('App Theme', chosen)
        : AppPalette.all[_index];
  }

  @override
  void cycle() {
    assert(() {
      setState(() => _index = (_index + 1) % AppPalette.all.length);
      return true;
    }());
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, buildAppTheme(palette.colors));
}

/// Reads the tokens in scope, briefly.
///
/// `context.colors.textSecondary`, `context.text.price`. Both fall back to the
/// shipping palette, so a widget still renders correctly when it is built
/// outside the app's theme — a widget test or a preview.
extension AppThemeContext on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ??
      AppPalette.midnightNavyTangerineLight;

  AppTextStyles get text =>
      Theme.of(this).extension<AppTextStyles>() ??
      AppTextStyles.of(AppPalette.midnightNavyTangerineLight);

  /// True when the platform asks for reduced motion.
  bool get reducedMotion => AppMotion.reduced(this);
}
