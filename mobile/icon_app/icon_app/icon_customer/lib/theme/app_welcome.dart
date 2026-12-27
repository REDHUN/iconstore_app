import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'app_motion.dart';
import 'app_palette.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// One picture on a welcome page, and where it is on the drawing.
@immutable
class WelcomePart {
  final String name;
  final Rect place;

  /// One way up or down. Null for a picture that stands still.
  final Duration? float;

  /// A person comes in from the side; everything else is a small thing round
  /// them.
  final bool person;

  const WelcomePart(this.name, this.place, {this.float, this.person = false});
}

/// ─────────────────────────────────────────────────────────────────────────────
/// The welcome screens: their colours, their measurements and their movement.
///
/// Drawn for a screen 412 wide and 915 high. The places of the pictures are
/// those of the drawing; [WelcomeLayout] says where they come on a phone.
/// ─────────────────────────────────────────────────────────────────────────────
class AppWelcome {
  const AppWelcome._();

  // ── Colour ─────────────────────────────────────────────────────────────────
  static const ground = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppPalette.welcomeTop, AppPalette.welcomeFoot],
    stops: [0, 620 / 915],
  );
  static const groundFoot = AppPalette.welcomeFoot;
  static const ink = AppPalette.headerMark;
  static const panel = AppPalette.white;
  static const skipGround = AppPalette.white86;
  static const dot = AppPalette.welcomeDot;
  static const dotOpen = AppPalette.splashMark;

  // ── Type ───────────────────────────────────────────────────────────────────
  static TextStyle heading(AppTextStyles text) =>
      text.display.copyWith(color: AppPalette.headerInk);

  static TextStyle body(AppTextStyles text) => text.body.copyWith(
    fontSize: 16,
    height: 24 / 16,
    color: AppPalette.headerText,
  );

  static TextStyle button(AppTextStyles text) => text.button.copyWith(
    fontSize: 17,
    height: 22 / 17,
    color: AppPalette.white,
  );

  static TextStyle skip(AppTextStyles text) =>
      text.buttonSmall.copyWith(color: ink);

  // ── Size ───────────────────────────────────────────────────────────────────
  static const logoHeight = 30.0;
  static const skipHeight = 44.0;
  static const skipPad = EdgeInsets.symmetric(horizontal: AppSpacing.s20);
  static const skipSide = AppSpacing.s16;
  static const buttonHeight = 56.0;
  static const buttonRadius = AppRadius.cardR;
  static const side = AppSpacing.s24;

  static const headingGap = 10.0;

  /// Words that are higher than their room fade out at its foot, which says that
  /// there is more to scroll to.
  static const moreFade = AppSpacing.s24;

  static Shader more(Rect room) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: const [AppPalette.white, AppPalette.transparent],
    stops: [math.max(0, 1 - moreFade / room.height), 1],
  ).createShader(room);

  static const dotSize = 6.0;
  static const dotLength = 24.0;
  static const dotGap = 8.0;

  // ── Movement ───────────────────────────────────────────────────────────────
  /// One page to the next with the button: quick at first, soft at the end.
  static const turn = Duration(milliseconds: 560);
  static const turnCurve = AppMotion.curve;

  static const _personShift = 150.0;
  static const _wordsShift = 28.0;
  static const _itemRise = 14.0;

  /// How far a float goes, up and also down.
  static const floatReach = 4.0;
  static const floatCurve = AppMotion.curveLoop;

  /// Where in its float a picture begins, one after the other, so that no two
  /// move together.
  static const floatFrom = [0.5, 0.1, 0.8, 0.3, 0.95, 0.6];

  /// How much of the page may be gone before a part of it cannot be seen. The
  /// words are gone halfway, so two headings are never read on top of each
  /// other. With the button the small things begin after about 240 ms.
  static const _personGone = 0.8;
  static const _wordsGone = 0.45;
  static const _itemGone = 0.18;

  static double _strength(double away, double gone) =>
      (1 - away.abs() / gone).clamp(0.0, 1.0);

  /// How strong each part is, and how far from its place, on a page that is
  /// [away] from the open one: 1 is one page to the right, -1 one to the left.
  static double personStrength(double away) => _strength(away, _personGone);
  static double wordsStrength(double away) => _strength(away, _wordsGone);
  static double itemStrength(double away) => _strength(away, _itemGone);

  static Offset personMove(double away) => Offset(_personShift * away, 0);
  static Offset wordsMove(double away) => Offset(_wordsShift * away, 0);
  static Offset itemMove(double away) =>
      Offset(0, _itemRise * (1 - itemStrength(away)));

  // ── The pictures, from back to front ───────────────────────────────────────
  static const background = WelcomePart(
    'background',
    Rect.fromLTWH(0, 0, 412, 620),
  );

  static const _s40 = Duration(milliseconds: 4000);
  static const _s45 = Duration(milliseconds: 4500);
  static const _s50 = Duration(milliseconds: 5000);
  static const _s55 = Duration(milliseconds: 5500);

  static const pages = <List<WelcomePart>>[
    [
      WelcomePart('item_ring', Rect.fromLTWH(54, 206, 84, 84)),
      WelcomePart('item_phone', Rect.fromLTWH(12, 406, 93, 120), float: _s55),
      WelcomePart(
        'item_star_orange',
        Rect.fromLTWH(70, 150, 44, 44),
        float: _s45,
      ),
      WelcomePart('welcome_1', Rect.fromLTWH(12, 133, 371, 428), person: true),
      WelcomePart('item_bag', Rect.fromLTWH(296, 355, 112, 130), float: _s50),
      WelcomePart(
        'item_star_blue',
        Rect.fromLTWH(349, 301, 34, 34),
        float: _s40,
      ),
    ],
    [
      WelcomePart('item_shield', Rect.fromLTWH(12, 187, 101, 118), float: _s55),
      WelcomePart('item_check', Rect.fromLTWH(330, 204, 68, 68), float: _s45),
      WelcomePart('item_phone', Rect.fromLTWH(274, 262, 87, 112), float: _s50),
      WelcomePart('welcome_2', Rect.fromLTWH(-8, 133, 371, 428), person: true),
      // Stands on the floor.
      WelcomePart('item_parcel', Rect.fromLTWH(242, 418, 152, 128)),
      WelcomePart(
        'item_star_orange',
        Rect.fromLTWH(273, 165, 38, 38),
        float: _s40,
      ),
    ],
    [
      WelcomePart('item_check', Rect.fromLTWH(167, 173, 78, 78), float: _s45),
      WelcomePart('item_tag', Rect.fromLTWH(164, 424, 85, 92), float: _s55),
      WelcomePart('welcome_3', Rect.fromLTWH(-40, 208, 493, 352), person: true),
      WelcomePart(
        'item_star_orange',
        Rect.fromLTWH(39, 167, 38, 38),
        float: _s40,
      ),
      WelcomePart(
        'item_star_blue',
        Rect.fromLTWH(344, 164, 32, 32),
        float: _s50,
      ),
    ],
    [
      WelcomePart('item_shield', Rect.fromLTWH(6, 346, 96, 112), float: _s55),
      WelcomePart(
        'item_star_orange',
        Rect.fromLTWH(42, 202, 40, 40),
        float: _s45,
      ),
      WelcomePart(
        'item_wrench',
        Rect.fromLTWH(297, 361, 118, 118),
        float: _s50,
      ),
      WelcomePart('welcome_4', Rect.fromLTWH(18, 133, 371, 428), person: true),
      WelcomePart(
        'item_star_blue',
        Rect.fromLTWH(355, 301, 34, 34),
        float: _s40,
      ),
    ],
  ];
}

/// ─────────────────────────────────────────────────────────────────────────────
/// Where the parts of the welcome screens come on one screen.
///
/// From the bottom up: the button above the phone's own buttons, the dots, the
/// words. The panel holds these, and is as high as the drawing's unless the
/// words need more. The pictures get what is left under the logo, all of them
/// and the round background at one size, so that they stay together.
///
/// On a screen that is wider than high the panel is on the right and the
/// pictures on the left.
/// ─────────────────────────────────────────────────────────────────────────────
@immutable
class WelcomeLayout {
  static const _width = 412.0;
  static const _panel = 332.0;
  static const _panelTop = AppSpacing.s32;
  static const _buttonFoot = 36.0;
  static const _dotsFoot = 29.0;

  /// Under the words, at the least: a short phone gives up the rest of the room
  /// there before the pictures get smaller.
  static const _wordsFoot = AppSpacing.s20;

  /// The least that is kept for the words, and before that for the pictures.
  /// Past it the words scroll.
  static const _leastWords = 40.0;
  static const _leastStage = 120.0;

  /// The highest hair and the soles of the shoes on the drawing. The files have
  /// clear room round what is drawn.
  static const _hair = 138.0;
  static const _soles = 557.0;
  static const _solesFoot = 26.0;
  static const _most = 1.5;

  final bool sideways;
  final Rect panel;
  final Rect words;
  final Rect button;

  /// The middle of the dots, at their left end.
  final Offset dots;

  /// The row of the logo and Skip.
  final Rect bar;

  /// What the pictures may take.
  final Rect stage;

  /// How large the pictures are, against the drawing.
  final double scale;
  final Offset _floor;

  const WelcomeLayout._({
    required this.sideways,
    required this.panel,
    required this.words,
    required this.button,
    required this.dots,
    required this.bar,
    required this.stage,
    required this.scale,
    required this._floor,
  });

  static bool _isSideways(Size screen) => screen.width > screen.height;

  static double _panelLeft(Size screen) =>
      _isSideways(screen) ? screen.width / 2 : 0;

  static double _wordsLeft(Size screen, EdgeInsets inset) =>
      _panelLeft(screen) +
      AppWelcome.side +
      (_isSideways(screen) ? 0 : inset.left);

  static double wordsWidth(Size screen, EdgeInsets inset) => math.max(
    0,
    screen.width - AppWelcome.side - inset.right - _wordsLeft(screen, inset),
  );

  /// [inset] is what the phone keeps for its clock, its buttons and its camera;
  /// [wordsHeight] is the highest of the four texts.
  factory WelcomeLayout(
    Size screen,
    EdgeInsets inset, {
    required double wordsHeight,
  }) {
    final sideways = _isSideways(screen);
    final left = _panelLeft(screen);
    final bar = Rect.fromLTRB(
      inset.left + AppWelcome.side,
      inset.top + AppSpacing.s4,
      screen.width - inset.right - AppWelcome.skipSide,
      inset.top + AppSpacing.s4 + AppSize.minTap,
    );
    final top = bar.bottom + AppSpacing.s4;

    final foot =
        _wordsFoot +
        AppWelcome.dotSize +
        _dotsFoot +
        AppWelcome.buttonHeight +
        _buttonFoot +
        inset.bottom;
    final tight = _panelTop + wordsHeight + foot;

    final stageWidth = sideways ? left - inset.left : screen.width;
    final wanted = math.min(stageWidth / _width, _most);

    final double height;
    if (sideways) {
      height = screen.height - top;
    } else {
      final under = screen.height - top - _solesFoot;
      // As much as leaves the pictures at full size, between what the words
      // need and what is drawn.
      final easy = math.max(
        tight,
        math.min(
          math.max(_panel + inset.bottom, tight),
          under - (_soles - _hair) * wanted,
        ),
      );
      height = math.min(
        easy,
        math.max(under - _leastStage, _panelTop + _leastWords + foot),
      );
    }
    final panel = Rect.fromLTRB(
      left,
      math.max(0, screen.height - height),
      screen.width,
      screen.height,
    );

    final floor = sideways
        ? screen.height - inset.bottom - _solesFoot
        : panel.top - _solesFoot;
    final scale = math.max(
      0.0,
      math.min(wanted, (floor - top) / (_soles - _hair)),
    );

    final wordsLeft = _wordsLeft(screen, inset);
    final button = Rect.fromLTWH(
      wordsLeft,
      screen.height - inset.bottom - _buttonFoot - AppWelcome.buttonHeight,
      wordsWidth(screen, inset),
      AppWelcome.buttonHeight,
    );
    final dots = Offset(
      wordsLeft,
      button.top - _dotsFoot - AppWelcome.dotSize / 2,
    );
    final wordsTop = panel.top + _panelTop;
    return WelcomeLayout._(
      sideways: sideways,
      panel: panel,
      words: Rect.fromLTRB(
        wordsLeft,
        wordsTop,
        button.right,
        math.max(wordsTop, screen.height - foot),
      ),
      button: button,
      dots: dots,
      bar: bar,
      stage: Rect.fromLTRB(
        0,
        0,
        sideways ? left : screen.width,
        sideways ? screen.height : panel.top,
      ),
      scale: scale,
      floor: Offset(
        sideways ? (inset.left + left) / 2 : screen.width / 2,
        floor,
      ),
    );
  }

  /// The place on this screen of something at [drawn] on the drawing.
  Rect place(Rect drawn) => Rect.fromLTWH(
    _floor.dx + (drawn.left - _width / 2) * scale,
    _floor.dy + (drawn.top - _soles) * scale,
    drawn.width * scale,
    drawn.height * scale,
  );
}
