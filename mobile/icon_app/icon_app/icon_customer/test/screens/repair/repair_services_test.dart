import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/screens/repair_issues/repair_issues_screen.dart';
import 'package:icon_customer/screens/repair_issues/widgets/repair_about.dart';
import 'package:icon_customer/screens/repair_issues/widgets/repair_price_tile.dart';
import 'package:icon_customer/ui/components/app_buttons.dart';

import '../../support/repair.dart';

final _screen = service(1, 'Screen Replacement', months: 6);
final _battery = service(2, 'Battery Replacement', months: 6);
final _port = service(3, 'Charging Port Repair', months: 3);
final _mic = service(4, 'Microphone Repair', months: 3);
final _water = service(5, 'Water Damage Treatment');

FakeRepair _shop({bool prices = true}) => FakeRepair(
  issues: [
    _screen,
    _battery,
    _port,
    {..._mic, 'duration': '45 mins'},
    _water,
  ],
  prices: prices
      ? [
          priceOf(11, _screen, 29291, {'duration': '60 mins'}),
          priceOf(12, _battery, 7140),
        ]
      : [],
);

Finder _row(String name) =>
    find.byWidgetPredicate((w) => w is RepairQuoteRow && w.line.name == name);

Finder _info(String name) =>
    find.byWidgetPredicate((w) => w is RepairInfoButton && w.line.name == name);

void main() {
  Future<void> show(
    WidgetTester tester, {
    FakeRepair? shop,
    List<int> chosen = const [],
    Map<int, String> names = const {},
    Size size = const Size(412, 1800),
    double text = 1,
  }) => pumpRepair(
    tester,
    shop ?? _shop(),
    RepairIssuesScreen(
      modelId: 7,
      preselectedIssueIds: chosen,
      issueNames: names,
    ),
    size: size,
    text: text,
  );

  testWidgets('a chosen service without a price is first, and ticked', (
    tester,
  ) async {
    await show(tester, chosen: [4]);
    final rows = tester.widgetList<RepairQuoteRow>(find.byType(RepairQuoteRow));
    expect(
      [for (final row in rows) row.line.name],
      ['Microphone Repair', 'Charging Port Repair', 'Water Damage Treatment'],
    );
    expect([for (final row in rows) row.selected], [true, false, false]);
    expect(find.textContaining('cannot price'), findsNothing);

    // It keeps its place when it is taken off again.
    await tester.tap(_row('Microphone Repair'));
    await tester.pump();
    final after = tester.widget<RepairQuoteRow>(
      find.byType(RepairQuoteRow).first,
    );
    expect(after.line.name, 'Microphone Repair');
    expect(after.selected, isFalse);
  });

  testWidgets('it is brought onto the screen once', (tester) async {
    await show(tester, chosen: [4], size: const Size(360, 640));
    final row = tester.getRect(_row('Microphone Repair'));
    expect(row.top, greaterThan(150));
    expect(row.bottom, lessThan(556));

    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 900));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(RepairPriceTile).first);
    await tester.pumpAndSettle();
    expect(find.text("What's the issue?").hitTestable(), findsOneWidget);
  });

  testWidgets('it is there too when the list of services did not arrive', (
    tester,
  ) async {
    await show(
      tester,
      shop: _shop()..issuesFail = true,
      chosen: [4],
      names: {4: 'Microphone Repair'},
    );
    expect(
      tester.widget<RepairQuoteRow>(_row('Microphone Repair')).selected,
      isTrue,
    );
  });

  testWidgets('the count says how many are still to quote', (tester) async {
    await show(tester);
    expect(find.text('0 repairs'), findsOneWidget);
    expect(find.text('Select service'), findsOneWidget);
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
      isNull,
    );

    await tester.tap(find.byType(RepairPriceTile).at(0));
    await tester.pump();
    expect(find.text('1 repair'), findsOneWidget);
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
      isNotNull,
    );

    await tester.tap(find.byType(RepairPriceTile).at(1));
    await tester.tap(_row('Charging Port Repair'));
    await tester.pump();
    expect(find.text('3 repairs, 1 to quote'), findsOneWidget);
    expect(find.text('₹36,431'), findsOneWidget);

    await tester.tap(find.byType(RepairPriceTile).at(0));
    await tester.tap(find.byType(RepairPriceTile).at(1));
    await tester.pump();
    expect(find.text('1 repair'), findsOneWidget);
    expect(find.text('Quote on visit'), findsOneWidget);
  });

  testWidgets('the i opens the sheet and does not add the service', (
    tester,
  ) async {
    await show(tester);
    await tester.tap(_info('Screen Replacement'));
    await tester.pumpAndSettle();
    expect(find.text('About Screen Replacement'), findsOneWidget);
    expect(find.text('6-month warranty · 60 mins'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('0 repairs'), findsOneWidget);

    // Also for a service without a price, which now has a time too.
    await tester.tap(_info('Microphone Repair'));
    await tester.pumpAndSettle();
    expect(find.text('3-month warranty · 45 mins'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('0 repairs'), findsOneWidget);
  });

  testWidgets('nothing in a card moves when it is added', (tester) async {
    await show(tester);
    List<Rect> places() => [
      tester.getRect(find.byType(RepairPriceTile).at(0)),
      tester.getRect(find.text('Screen Replacement')),
      tester.getRect(find.text('6-month warranty').first),
      tester.getRect(_info('Screen Replacement')),
      tester.getRect(find.byType(RepairPriceTile).at(1)),
    ];
    final before = places();
    await tester.tap(find.byType(RepairPriceTile).first);
    await tester.pumpAndSettle();
    expect(find.text('Added'), findsOneWidget);
    expect(places(), before);
  });

  testWidgets('without a warranty the line is left out', (tester) async {
    await show(
      tester,
      shop: FakeRepair(
        prices: [
          priceOf(15, _water, 1500, {
            'compare_price': 2000,
            'part_quality': 'Original',
          }),
        ],
      ),
    );
    expect(find.textContaining('warranty'), findsNothing);
    expect(find.text('Original'), findsOneWidget);
    expect(find.text('₹2,000'), findsOneWidget);
    expect(find.text('25% OFF'), findsOneWidget);
  });

  testWidgets('with no prices at all there is no "More repair services"', (
    tester,
  ) async {
    await show(tester, shop: _shop(prices: false));
    expect(find.text('More repair services'), findsNothing);
    expect(find.text('Quote after inspection'), findsOneWidget);
    expect(find.byType(RepairQuoteRow), findsNWidgets(5));
  });

  testWidgets('a screen reader hears what a tap does', (tester) async {
    final handle = tester.ensureSemantics();
    await show(tester, chosen: [3]);
    expect(
      find.bySemanticsLabel('Added: Charging Port Repair'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Add: Microphone Repair'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Add: Screen Replacement, from ₹29,291, 6-month warranty',
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('About Microphone Repair'), findsOneWidget);
    expect(find.bySemanticsLabel('1 repair, Quote on visit'), findsOneWidget);
    handle.dispose();
  });

  for (final (size, text) in [
    (const Size(360, 640), 1.0),
    (const Size(360, 640), 2.0),
    (const Size(915, 412), 1.0),
  ]) {
    testWidgets('it fits on ${size.width} x ${size.height} at $text', (
      tester,
    ) async {
      await show(tester, chosen: [1, 3], size: size, text: text);
      expect(tester.takeException(), isNull);
      expect(find.byType(PrimaryButton).hitTestable(), findsOneWidget);
    });
  }
}
