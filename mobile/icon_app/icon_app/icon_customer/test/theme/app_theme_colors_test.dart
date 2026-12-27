import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/theme/theme.dart';

const _own = AppThemeColors.own;

AppColors? _of({Color? main, Color? accent, Color? page, Color? text}) =>
    AppThemeColors.of(
      main: main ?? _own.actionPrimary,
      accent: accent ?? _own.accent,
      page: page ?? _own.pageGround,
      text: text ?? _own.textPrimary,
    );

Color _hex(String value) => AppPalette.tryHex(value)!;

void main() {
  test("the app's own four colours are the app's own look", () {
    expect(_of(), same(_own));
  });

  test('a colour of its own changes only what is made from it', () {
    final accent = _of(accent: _hex('0F5C4A'))!;
    expect(accent.accent, _hex('0F5C4A'));
    expect(accent.actionPrimary, _own.actionPrimary);
    expect(accent.headerGround, _own.headerGround);
    expect(accent.borderHairline, _own.borderHairline);
    expect(accent.textSecondary, _own.textSecondary);

    final main = _of(main: _hex('7A1F2B'))!;
    expect(main.accent, _own.accent);
    expect(main.accentWash, _own.accentWash);
    expect(main.textPrimary, _own.textPrimary);
    expect(main.pageGround, _own.pageGround);
    expect(main.headerGround, isNot(_own.headerGround));

    final page = _of(page: _hex('FFFBF2'))!;
    expect(page.pageGround, _hex('FFFBF2'));
    expect(page.surface, AppPalette.white, reason: 'the cards stay white');
    expect(page.actionPrimary, _own.actionPrimary);
  });

  test('what says something keeps its colour', () {
    final c = _of(
      main: _hex('7A1F2B'),
      accent: _hex('B45309'),
      page: _hex('FFFBF2'),
      text: _hex('2A1215'),
    )!;
    expect(
      [c.success, c.successWash, c.danger, c.dangerWash, c.warning, c.scrim],
      [
        _own.success,
        _own.successWash,
        _own.danger,
        _own.dangerWash,
        _own.warning,
        _own.scrim,
      ],
    );
  });

  // Every seventh of the way through each part of the colour, and with them the
  // yellows, whites and blacks that a careful person would not choose.
  test('words can be read in any main and accent colour', () {
    const steps = [0, 36, 73, 109, 146, 182, 219, 255];
    double off(Color a, Color b) => AppThemeColors.contrast(a, b);
    for (final page in [AppPalette.white, _hex('FFFBF2'), _hex('E3E9F5')]) {
      for (final r in steps) {
        for (final g in steps) {
          for (final b in steps) {
            final color = Color.fromARGB(255, r, g, b);
            final c = _of(main: color, accent: color, page: page)!;
            final why = '$color on $page';
            expect(
              off(c.onActionPrimary, c.actionPrimary),
              greaterThanOrEqualTo(4),
              reason: why,
            );
            expect(
              off(c.textOnInverse, c.surfaceInverse),
              greaterThanOrEqualTo(7),
              reason: why,
            );
            expect(
              off(c.textOnInverseMuted, c.surfaceInverse),
              greaterThanOrEqualTo(4.5),
              reason: why,
            );
            expect(
              off(c.accentSoft, c.surfaceInverse),
              greaterThanOrEqualTo(4.5),
              reason: why,
            );
            expect(off(c.textTertiary, page), greaterThanOrEqualTo(4.5));
            expect(
              off(c.borderHairline, page),
              greaterThan(1.12),
              reason: '$why: the edge of a card',
            );
          }
        }
      }
    }
  });

  test('colours that cannot be drawn with are no theme', () {
    expect(_of(page: _hex('1A3263')), isNull, reason: 'a dark page');
    expect(_of(text: _hex('C9D2E3')), isNull, reason: 'words nobody can read');
  });

  test('the top of the app is made of the main colour', () {
    final own = AppMasthead.panel(_own)!.colors;
    expect(own, [
      AppPalette.panelLight,
      AppPalette.panelMid,
      AppPalette.panelFoot,
    ]);
    expect(AppMasthead.behindTabs(_own), AppPalette.night);
    final red = _of(main: _hex('7A1F2B'))!;
    for (final color in [
      ...AppMasthead.panel(red)!.colors,
      AppMasthead.behindTabs(red),
    ]) {
      expect(color.r, greaterThan(color.b), reason: '$color is still blue');
      expect(
        AppThemeColors.contrast(color, AppPalette.white),
        greaterThanOrEqualTo(4.5),
      );
    }
  });
}
