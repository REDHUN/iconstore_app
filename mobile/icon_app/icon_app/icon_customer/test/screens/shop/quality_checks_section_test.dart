import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/screens/shop/models/home_layout_model.dart';
import 'package:icon_customer/screens/shop/widgets/quality_checks_section.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/components.dart';

import '../../support/components.dart';
import '../../support/home_layouts.dart';

const _picture = 'https://example.test/checks.png';

Finder _point(int i) => find.byKey(ValueKey('point $i'));

/// The tab a screen reader would call chosen.
String _chosen(WidgetTester tester) =>
    ['Cameras', 'Screen', 'Battery', 'Buttons'].firstWhere(
      (title) =>
          tester
              .getSemantics(find.bySemanticsLabel(title))
              .getSemanticsData()
              .flagsCollection
              .isSelected
              .toBoolOrNull() ??
          false,
    );

/// The sentence that can be seen; the others are laid out under it.
String _sentence(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(
        of: find.byWidgetPredicate(
          (w) => w is AnimatedOpacity && w.opacity == 1 && w.child is Semantics,
        ),
        matching: find.byType(Text),
      ),
    )
    .data!;

void main() {
  setUpAll(loadAppFonts);

  testWidgets('a point and its tab are one choice', (tester) async {
    final handle = tester.ensureSemantics();
    await havePicture(tester, _picture, width: AppHome.checksPhone.width);
    await pumpSection(tester, checksSection());
    await tester.pump();

    expect(_chosen(tester), 'Cameras');
    expect(_sentence(tester), startsWith('Every lens'));

    await tester.tap(_point(2));
    await tester
        .pumpAndSettle(
          const Duration(milliseconds: 50),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 2),
        )
        .catchError((_) => 0);
    expect(_chosen(tester), 'Battery');
    expect(_sentence(tester), startsWith('Battery health'));

    await tester.tap(find.text('Screen'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(_chosen(tester), 'Screen');
    expect(_sentence(tester), startsWith('We look for marks'));
    handle.dispose();
  });

  testWidgets('the points are where the server put them, and big enough', (
    tester,
  ) async {
    await havePicture(tester, _picture, width: AppHome.checksPhone.width);
    await pumpSection(tester, checksSection());
    await tester.pump();
    final phone = tester.getRect(find.byType(TilePicture));
    expect(phone.size, AppHome.checksPhone);
    final point = tester.getRect(_point(3));
    expect(point.size, const Size.square(AppSize.minTap));
    expect(point.center.dx, closeTo(phone.left + phone.width * 0.88, 0.5));
    expect(point.center.dy, closeTo(phone.top + phone.height * 0.35, 0.5));
  });

  testWidgets('no picture, no points: the tabs still work', (tester) async {
    await pumpSection(tester, checksSection());
    await tester.pump(const Duration(seconds: 1));
    expect(_point(0), findsNothing);
    await tester.tap(find.text('Buttons'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(_sentence(tester), 'Every button is tested.');
  });

  testWidgets('choosing another check does not move the page', (tester) async {
    await pumpSection(tester, checksSection(), width: 360);
    final before = tester.getSize(find.byType(QualityChecksSection));
    await tester.tap(find.text('Screen'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.getSize(find.byType(QualityChecksSection)), before);
  });

  testWidgets('the button needs words and somewhere to go', (tester) async {
    final opened = await pumpSection(tester, checksSection());
    await tester.tap(find.byType(PillButton));
    expect(opened.single.type, 'products');
    expect(
      tester.getSize(find.byType(PillButton)).height,
      greaterThanOrEqualTo(AppSize.minTap),
    );
    await pumpSection(tester, checksSection(action: {'type': 'none'}));
    expect(find.byType(PillButton), findsNothing);
    await pumpSection(tester, checksSection(config: {'cta_label': null}));
    expect(find.byType(PillButton), findsNothing);
  });

  test('a point the server got wrong is left out, and its tab kept', () {
    for (final bad in [
      null,
      'left',
      [0.2],
      [2, 0.5],
      ['a', 'b'],
    ]) {
      final checks = QualityChecksSection.checksOf(
        HomeSectionModel.fromJson(
          checksSection(
            config: {
              'points': [
                bad,
                [0.5, 0.5],
              ],
            },
          ),
        ),
      );
      expect(checks, hasLength(4), reason: '$bad');
      expect(checks[0].point, isNull, reason: '$bad');
      expect(checks[1].point, const Offset(0.5, 0.5));
      expect(checks[3].point, isNull);
    }
  });

  testWidgets('a pale colour from the server does not hide the words', (
    tester,
  ) async {
    await pumpSection(
      tester,
      checksSection(config: {'bg_color': '#FFFFFF', 'bg_color_end': '#EEEEEE'}),
    );
    final box = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(QualityChecksSection),
            matching: find.byType(DecoratedBox),
          ),
        )
        .first;
    final gradient = (box.decoration as BoxDecoration).gradient!;
    expect(gradient.colors.every(AppHome.isDark), isTrue);
  });

  testWidgets('it fits at 360 with large type, and reduced motion is still', (
    tester,
  ) async {
    await pumpSection(
      tester,
      checksSection(),
      width: 360,
      textScale: 1.6,
      reducedMotion: true,
    );
    expectNoOverflow(tester);
    await tester.tap(find.text('Battery'));
    await tester.pump();
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });
}
