import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'app_colors.dart';
import 'app_market.dart';
import 'app_motion.dart';
import 'app_palette.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_theme_colors.dart';
import 'app_typography.dart';
import 'app_welcome.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The login page: its colours, its measurements and its movement.
///
/// Drawn for a screen 412 wide and 915 high; [LoginLayout] says where things
/// come on a phone. The sky, the pictures, the logo and Close always look the
/// same, like the welcome screens. What is on the white panel takes the theme
/// from Odoo, and in the app's own colours the shades of the drawing.
/// ─────────────────────────────────────────────────────────────────────────────
class AppLogin {
  const AppLogin._();

  // ── The top: always the same ───────────────────────────────────────────────
  static const ground = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppPalette.welcomeTop, AppPalette.welcomeFoot],
    stops: [0, 0.4],
  );
  static const ink = AppPalette.headerMark;
  static const closeGround = AppPalette.white86;

  static const light = Rect.fromLTWH(46, 112, 320, 320);
  static const lightFill = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppPalette.white, AppPalette.loginLight],
    stops: [0, 0.75],
  );

  /// From back to front. They stand on the panel, which covers the boy from the
  /// chest down.
  static const pictures = [
    WelcomePart(
      'item_shield',
      Rect.fromLTWH(34, 176, 79, 92),
      float: Duration(milliseconds: 5500),
    ),
    WelcomePart(
      'item_star_orange',
      Rect.fromLTWH(78, 128, 38, 38),
      float: Duration(milliseconds: 4500),
    ),
    WelcomePart('welcome_1', Rect.fromLTWH(22, 100, 371, 428), person: true),
  ];

  /// The message beside the phone, once the code has been sent.
  static const bubble = Rect.fromLTWH(279, 238, 115, 44);
  static const bubbleFill = AppPalette.white;
  static const bubbleR = BorderRadius.only(
    topLeft: Radius.circular(22),
    topRight: Radius.circular(6),
    bottomLeft: Radius.circular(22),
    bottomRight: Radius.circular(22),
  );
  static final bubbleShadow = [
    BoxShadow(
      color: AppPalette.marketShadow.withValues(alpha: 0.13),
      blurRadius: 26,
      offset: const Offset(0, 10),
    ),
  ];
  static const bubbleFrom = 0.6;
  static const bubbleDot = 8.0;
  static const bubbleGap = 7.0;
  static const bubbleDots = [
    AppPalette.splashMark,
    AppPalette.splashMark,
    AppPalette.splashMark,
    ink,
    ink,
    ink,
  ];

  // ── The panel's colours ────────────────────────────────────────────────────
  static const _own = AppThemeColors.own;

  static bool _ownMain(AppColors c) => c.actionPrimary == _own.actionPrimary;

  /// The ring round what is being typed in.
  static List<BoxShadow> _ring(Color color) => [
    BoxShadow(color: color.withValues(alpha: 0.18), spreadRadius: 4),
  ];

  /// A field, or one box of the code.
  static BoxDecoration box(
    AppColors c, {
    required bool open,
    bool wrong = false,
    bool filled = false,
    BorderRadius radius = AppRadius.cardR,
  }) {
    final market = MarketColors.of(c);
    return BoxDecoration(
      color: !filled
          ? c.surface
          : _ownMain(c) && c.pageGround == _own.pageGround
          ? AppPalette.loginDigit
          : c.surfaceMuted,
      borderRadius: radius,
      border: Border.all(
        color: wrong
            ? c.danger
            : open
            ? market.mark
            : market.fieldEdge,
        width: line,
      ),
      boxShadow: open ? _ring(wrong ? c.danger : market.scope) : const [],
    );
  }

  /// A small icon on its tile.
  static Color mark(AppColors c) =>
      _ownMain(c) ? AppPalette.loginMark : c.mainInk;

  /// "Change number": the accent, where it can be read as words.
  static Color change(AppColors c) =>
      AppThemeColors.contrast(c.accent, c.surface) >= 4.5
      ? c.accent
      : c.mainInk;

  static final panelShadow = [
    BoxShadow(
      color: AppPalette.marketShadow.withValues(alpha: 0.12),
      blurRadius: 30,
      offset: const Offset(0, -10),
    ),
  ];

  // ── Type ───────────────────────────────────────────────────────────────────
  static Color _label(AppTextStyles t) => t.body.color == _own.textSecondary
      ? AppPalette.loginLabel
      : t.body.color!;

  static TextStyle heading(AppTextStyles t) =>
      t.flowTitle.copyWith(color: AppMarket.ink(t));
  static TextStyle sheetTitle(AppTextStyles t) => t.flowTitle.copyWith(
    fontSize: 24,
    height: 30 / 24,
    color: AppMarket.ink(t),
  );
  static TextStyle label(AppTextStyles t) => t.label.copyWith(
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    color: _label(t),
  );
  static TextStyle labelRest(AppTextStyles t) =>
      label(t).copyWith(fontWeight: FontWeight.w400, color: AppMarket.quiet(t));
  static TextStyle benefit(AppTextStyles t) =>
      t.bodySmall.copyWith(color: _label(t));
  static TextStyle small(AppTextStyles t) => AppMarket.spec(t);
  static TextStyle wrong(AppTextStyles t, AppColors c) =>
      small(t).copyWith(color: c.danger);
  static TextStyle sent(AppTextStyles t) =>
      t.body.copyWith(color: AppMarket.quiet(t));
  static TextStyle sentTo(AppTextStyles t) =>
      t.body.copyWith(fontWeight: FontWeight.w600, color: AppMarket.ink(t));

  static TextStyle typed(AppTextStyles t) => t.body.copyWith(
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w500,
    color: AppMarket.ink(t),
  );
  static TextStyle hint(AppTextStyles t) => typed(
    t,
  ).copyWith(fontWeight: FontWeight.w400, color: AppMarket.hint(t).color);
  static TextStyle country(AppTextStyles t) =>
      typed(t).copyWith(fontSize: 17, height: 24 / 17);
  static TextStyle digit(AppTextStyles t) => t.body.copyWith(
    fontSize: 24,
    height: 30 / 24,
    fontWeight: FontWeight.w600,
    color: AppMarket.ink(t),
  );

  static TextStyle button(AppTextStyles t) =>
      t.button.copyWith(fontSize: 17, height: 24 / 17);
  static TextStyle google(AppTextStyles t) =>
      button(t).copyWith(color: AppMarket.ink(t));
  static TextStyle quietButton(AppTextStyles t) =>
      t.buttonSmall.copyWith(color: _label(t));
  static TextStyle staff(AppTextStyles t) =>
      t.label.copyWith(letterSpacing: 0, color: _label(t));

  // ── Size ───────────────────────────────────────────────────────────────────
  static const side = AppSpacing.s24;
  static const panelR = BorderRadius.vertical(
    top: Radius.circular(AppRadius.sheet),
  );
  static const panelTop = 26.0;

  static const closeSide = AppSpacing.s16;
  static const closeIcon = 22.0;
  static const logoHeight = 34.0;

  static const line = 1.5;
  static const control = 56.0;
  static const controlR = AppRadius.cardR;
  static const fieldPad = 14.0;
  static const fieldSide = AppSpacing.s16;
  static const ruleHeight = 24.0;
  static const googleMark = 22.0;
  static const labelGap = 6.0;

  /// Between the parts of the second step.
  static const stepGap = 18.0;
  static const sentGap = 2.0;
  static const testGap = 10.0;
  static const testPad = EdgeInsets.symmetric(horizontal: 14, vertical: 10);

  static const digits = 6;
  static const digitHeight = 60.0;
  static const digitGap = 9.0;
  static const digitR = AppRadius.buttonR;

  /// Kept free above and below a digit that the phone's text size makes higher
  /// than its box was drawn for.
  static const digitRoom = AppSpacing.s8;

  static const benefitHeight = 44.0;
  static const tile = 36.0;
  static const tileIcon = 18.0;
  static const tileR = BorderRadius.all(Radius.circular(12));
  static const sheetTile = 44.0;
  static const sheetTileIcon = 20.0;
  static const sheetTileR = BorderRadius.all(Radius.circular(14));

  /// The terms take two lines, also where there would be room for one.
  static const termsMost = 320.0;

  // ── Movement ───────────────────────────────────────────────────────────────
  /// The panel going up when the keyboard comes, and back.
  static const lift = Duration(milliseconds: 420);
  static const liftCurve = AppMotion.curve;

  /// How far the pictures go up while they fade.
  static const pictureRise = 60.0;
}

/// ─────────────────────────────────────────────────────────────────────────────
/// Where the parts of the login page come on one screen.
///
/// The pictures stand on the panel, all at one size, in what is left under the
/// logo. A short phone gets smaller pictures and the same words. On its side, or
/// on a tablet, there are no pictures and the panel is in the middle.
/// ─────────────────────────────────────────────────────────────────────────────
@immutable
class LoginLayout {
  static const _width = 412.0;
  static const _height = 915.0;
  static const _panel = 318.0;
  static const _tablet = 600.0;
  static const _panelMost = 480.0;

  /// The highest hair on the drawing.
  static const _hair = 112.0;

  static const _barTop = AppSpacing.s4;
  static const _underLogo = 20.0;

  final bool pictures;

  /// The middle of the row of Close and the logo, from the top.
  final double bar;

  /// The left edge and the width of the panel.
  final double left;
  final double width;

  /// The top of the panel, and where it is while the keyboard is open.
  final double top;
  final double topOpen;

  /// How large the pictures are, against the drawing.
  final double scale;
  final double _middle;

  const LoginLayout._({
    required this.pictures,
    required this.bar,
    required this.left,
    required this.width,
    required this.top,
    required this.topOpen,
    required this.scale,
    required this._middle,
  });

  /// [inset] is what the phone keeps for its clock, its buttons and its camera.
  factory LoginLayout(Size screen, EdgeInsets inset) {
    final pictures =
        screen.width <= screen.height && screen.shortestSide < _tablet;
    final bar = inset.top + _barTop + AppSize.minTap / 2;
    final topOpen = bar + AppLogin.logoHeight / 2 + _underLogo;
    final across = screen.width - inset.left - inset.right;
    final width = pictures ? across : math.min(across, _panelMost);
    final top = !pictures
        ? topOpen
        : math.max(
            topOpen,
            _panel * math.min(screen.width / _width, screen.height / _height),
          );
    final under = bar + AppSize.minTap / 2;
    return LoginLayout._(
      pictures: pictures,
      bar: bar,
      left: inset.left + (across - width) / 2,
      width: width,
      top: top,
      topOpen: topOpen,
      scale: math.max(
        0,
        math.min(screen.width / _width, (top - under) / (_panel - _hair)),
      ),
      middle: screen.width / 2,
    );
  }

  /// The place on this screen of something at [drawn] on the drawing.
  Rect place(Rect drawn) => Rect.fromLTWH(
    _middle + (drawn.left - _width / 2) * scale,
    top + (drawn.top - _panel) * scale,
    drawn.width * scale,
    drawn.height * scale,
  );
}
