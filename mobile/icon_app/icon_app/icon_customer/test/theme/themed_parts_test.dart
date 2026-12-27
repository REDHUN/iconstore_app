import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/colors/legacy_colors.dart';
import 'package:icon_customer/core/design.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/navy_header.dart';

const _own = AppThemeColors.own;

Color _hex(String value) => AppPalette.tryHex(value)!;

AppColors _theme(String main, String accent, String page, String text) =>
    AppThemeColors.of(
      main: _hex(main),
      accent: _hex(accent),
      page: _hex(page),
      text: _hex(text),
    )!;

final _themes = {
  'dark red': _theme('7A1F2B', 'B45309', 'FFFBF2', '2A1215'),
  'yellow': _theme('F5C518', 'C2410C', 'FFFFFF', '111C36'),
  'green': _theme('0F5C4A', 'B4420C', 'FFFFFF', '10231E'),
};

void main() {
  // Every screen asks for a role now. With no theme from the shop it has to look
  // as it did when it asked for one of these.
  test("the old names and the roles agree in the app's own colours", () {
    expect(
      {
        'primary': LegacyColors.primary,
        'accent': LegacyColors.accent,
        'card': LegacyColors.card,
        'background': LegacyColors.background,
        'textPrimary': LegacyColors.textPrimary,
        'textSecondary': LegacyColors.textSecondary,
        'textDisabled': LegacyColors.textDisabled,
        'border': LegacyColors.border,
        'divider': LegacyColors.divider,
        'success': LegacyColors.success,
        'error': LegacyColors.error,
        'warning': LegacyColors.warning,
      },
      {
        'primary': _own.actionPrimary,
        'accent': _own.accent,
        'card': _own.surface,
        'background': _own.pageGround,
        'textPrimary': _own.textPrimary,
        'textSecondary': _own.textSecondary,
        'textDisabled': _own.textDisabled,
        'border': _own.borderHairline,
        'divider': _own.borderHairline,
        'success': _own.success,
        'error': _own.danger,
        'warning': _own.warning,
      },
    );
  });

  test("in the app's own colours nothing is moved to be read", () {
    expect(_own.mainBlock, _own.actionPrimary);
    expect(_own.mainInk, _own.actionPrimary);
    expect(_own.onAccent, AppPalette.white);
    for (final ground in [_own.accent, _own.surfaceInverse, _own.surface]) {
      expect(_own.inkOn(ground), _own.textPrimary);
      expect(_own.markOn(ground), _own.accent);
      expect(_own.mainOn(ground), _own.actionPrimary);
    }
  });

  test("the Marketplace and the product page keep the app's own drawing", () {
    final m = MarketColors.of(_own);
    expect(
      [m.fill, m.mark, m.orange, m.saved, m.ground, m.scope],
      [
        AppPalette.headerMark,
        AppPalette.headerMark,
        AppPalette.headerOpen,
        AppPalette.splashMark,
        AppPalette.splashGround,
        AppPalette.conditionGood,
      ],
    );
    expect(m.sellGround.colors, [
      AppPalette.marketSellFrom,
      AppPalette.marketSellTo,
    ]);
    expect(AppProduct.sky(_own).colors, [
      AppPalette.stageTop,
      AppPalette.stageFoot,
    ]);
    expect(AppProduct.exchangeGround(_own).colors, [
      AppPalette.exchangeFrom,
      AppPalette.exchangeTo,
    ]);
    expect(AppProduct.mark(_own), AppPalette.stageMark);
  });

  _themes.forEach((name, c) {
    test('$name: words and marks can be read where they are drawn', () {
      void reads(String what, Color ink, Color ground, [double least = 4.5]) =>
          expect(
            AppThemeColors.contrast(ink, ground),
            greaterThanOrEqualTo(least),
            reason: what,
          );
      final m = MarketColors.of(c);
      reads('quiet words on a filled card', c.textOnInverseMuted, c.mainBlock);
      reads('a link on the page', c.mainInk, c.pageGround);
      reads('words on the accent', c.onAccent, c.accent);
      // The app's own orange, which a theme with the same accent keeps, is for
      // large words.
      reads('the open half of the switch', m.onOrange, m.orange, 3);
      reads('a chosen filter', m.onFill, m.fill, 4);
      reads('the name of a colour', AppProduct.mark(c), AppPalette.white);
      for (final ground in [c.mainBlock, c.surfaceInverse, c.actionPrimary]) {
        reads('a mark on a block', c.markOn(ground), ground, 3);
      }
      for (final ground in [
        ...AppProduct.sky(c).colors,
        ...AppProduct.exchangeGround(c).colors,
        ...m.sellGround.colors,
      ]) {
        reads('the text colour on a tint', c.textPrimary, ground, 7);
      }
    });
  });

  testWidgets('a page takes its ground and its words from the theme', (
    tester,
  ) async {
    final theme = _themes['dark red']!;
    late IconTypeColors type;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(theme),
        home: Builder(
          builder: (context) {
            type = context.iconType;
            return const Stack(children: [SheetTop()]);
          },
        ),
      ),
    );
    expect(type.title.color, theme.textPrimary);
    final grounds = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(SheetTop),
            matching: find.byType(DecoratedBox),
          ),
        )
        .map((box) => (box.decoration as BoxDecoration).color);
    expect(grounds, contains(theme.pageGround));
  });
}
