import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/screens/repair_brand/repair_select_brand_screen.dart';
import 'package:icon_customer/screens/repair_landing/widgets/repair_chosen.dart';
import 'package:icon_customer/screens/repair_model/repair_select_model_screen.dart';

import '../../support/repair.dart';

final _phones = [
  phone(1, 'iPhone 16', 'iPhone 16'),
  phone(2, 'iPhone 18 Pro', 'iPhone 18'),
  phone(3, 'iPhone', false),
  phone(4, 'iPhone 16 Pro', 'iPhone 16'),
  phone(5, 'iPhone 18', 'iPhone 18'),
];

const _series = ['iPhone 18', 'iPhone 16'];

FakeRepair _shop() => FakeRepair(models: _phones, series: _series);

/// The names on the cards, from the first to the last.
List<String> _names(WidgetTester tester) {
  final names = {for (final phone in _phones) '${phone['name']}'};
  final found =
      find
          .byWidgetPredicate((w) => w is Text && names.contains(w.data))
          .evaluate()
          .where((e) => e.findAncestorWidgetOfExactType<RepairPill>() == null)
          .map((e) {
            final at = (e.renderObject! as RenderBox).localToGlobal(
              Offset.zero,
            );
            return (name: (e.widget as Text).data!, at: at);
          })
          .toList()
        ..sort(
          (a, b) => a.at.dy == b.at.dy
              ? a.at.dx.compareTo(b.at.dx)
              : a.at.dy.compareTo(b.at.dy),
        );
  return [for (final one in found) one.name];
}

void main() {
  test('the phones follow the series, and one without comes last', () {
    final sorted = repairModelsBySeries(_phones, _series);
    expect([for (final p in sorted) p['id']], [2, 5, 1, 4, 3]);
    // Nothing to go by: the order of the server.
    expect(
      [for (final p in repairModelsBySeries(_phones, const [])) p['id']],
      [1, 2, 3, 4, 5],
    );
  });

  group('Select Model', () {
    testWidgets('shows names without the brand, in the order of the series', (
      tester,
    ) async {
      await pumpRepair(
        tester,
        _shop(),
        const RepairSelectModelScreen(brand: apple),
      );
      expect(_names(tester), [
        'iPhone 18 Pro',
        'iPhone 18',
        'iPhone 16',
        'iPhone 16 Pro',
        'iPhone',
      ]);
      expect(find.text('Apple iPhone 16'), findsNothing);
      expect(find.text('5 models'), findsOneWidget);
    });

    testWidgets('a series shows its phones, and tapped again all of them', (
      tester,
    ) async {
      final shop = _shop();
      await pumpRepair(
        tester,
        shop,
        const RepairSelectModelScreen(brand: apple),
      );
      final pill = find.widgetWithText(RepairPill, 'iPhone 18');
      await tester.tap(pill);
      await tester.pumpAndSettle();
      expect(shop.asked.last.series, 'iPhone 18');
      expect(_names(tester), ['iPhone 18 Pro', 'iPhone 18']);

      await tester.tap(pill);
      await tester.pumpAndSettle();
      expect(shop.asked.last.series, isNull);
      expect(find.text('5 models'), findsOneWidget);
    });

    testWidgets('the search is open, waits a moment, and says "1 model"', (
      tester,
    ) async {
      final shop = _shop();
      await pumpRepair(
        tester,
        shop,
        const RepairSelectModelScreen(brand: apple),
      );
      await tester.enterText(find.byType(TextField), '16 pro');
      await tester.pump(const Duration(milliseconds: 200));
      expect(shop.asked, hasLength(1));
      await tester.pumpAndSettle();
      expect(shop.asked.last.query, '16 pro');
      expect(find.text('1 model'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Clear search'));
      await tester.pumpAndSettle();
      expect(shop.asked.last.query, '');
      expect(find.text('5 models'), findsOneWidget);
    });

    testWidgets('a slow answer does not take the place of a later one', (
      tester,
    ) async {
      final shop = _shop();
      await pumpRepair(
        tester,
        shop,
        const RepairSelectModelScreen(brand: apple),
      );
      final slow = shop.wait = Completer<void>();
      await tester.tap(find.widgetWithText(RepairPill, 'iPhone 18'));
      // The row takes no taps while it slides to the chosen series.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(shop.asked.last.series, 'iPhone 18');
      shop.wait = null;
      await tester.tap(find.widgetWithText(RepairPill, 'iPhone 18'));
      await tester.pumpAndSettle();
      slow.complete();
      await tester.pumpAndSettle();
      expect(find.text('5 models'), findsOneWidget);
    });

    testWidgets('nothing found can be left again', (tester) async {
      await pumpRepair(
        tester,
        _shop(),
        const RepairSelectModelScreen(brand: apple),
      );
      await tester.enterText(find.byType(TextField), 'nokia');
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text('No models found for this filter.'), findsOneWidget);
      await tester.tap(find.text('Show all models'));
      await tester.pumpAndSettle();
      expect(find.text('5 models'), findsOneWidget);
    });

    testWidgets('each half says what it changes', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpRepair(
        tester,
        _shop(),
        const RepairSelectModelScreen(
          brand: apple,
          preselectedIssueIds: [1],
          issueNames: {1: 'Screen Replacement'},
        ),
      );
      expect(find.bySemanticsLabel('Change service: Screen'), findsOneWidget);
      expect(find.bySemanticsLabel('Change brand: Apple'), findsOneWidget);
      expect(find.bySemanticsLabel('Step 1 of 3, Your Device'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('in very large text the halves stand one under the other', (
      tester,
    ) async {
      await pumpRepair(
        tester,
        _shop(),
        const RepairSelectModelScreen(
          brand: apple,
          preselectedIssueIds: [1],
          issueNames: {1: 'Screen Replacement'},
        ),
        size: const Size(360, 640),
        text: 2,
      );
      expect(
        tester.getTopLeft(find.text('Apple')).dy,
        greaterThan(tester.getBottomLeft(find.text('Screen')).dy),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('Select Brand', () {
    const brands = [
      apple,
      {'id': 2, 'name': 'Samsung', 'logo': null},
      {'id': 3, 'name': 'Nokia', 'logo': null},
    ];

    testWidgets('the search is open and finds a brand by its name', (
      tester,
    ) async {
      await pumpRepair(
        tester,
        FakeRepair(),
        const RepairSelectBrandScreen(initialBrands: brands),
      );
      expect(find.text('Samsung'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'nok');
      await tester.pump();
      expect(find.text('Nokia'), findsOneWidget);
      expect(find.text('Samsung'), findsNothing);

      await tester.enterText(find.byType(TextField), 'xyz');
      await tester.pump();
      expect(find.text('No brands match "xyz".'), findsOneWidget);
    });

    testWidgets('another service can be chosen, or none', (tester) async {
      await pumpRepair(
        tester,
        FakeRepair(
          issues: [
            service(1, 'Screen Replacement'),
            service(2, 'Battery Replacement'),
          ],
        ),
        const RepairSelectBrandScreen(
          initialBrands: brands,
          preselectedIssueIds: [1],
          issueNames: {1: 'Screen Replacement'},
        ),
      );
      Finder card(String name) =>
          find.textContaining('Service: $name', findRichText: true);
      expect(card('Screen'), findsOneWidget);

      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(RepairPill, 'Battery'));
      await tester.pumpAndSettle();
      expect(card('Battery'), findsOneWidget);

      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      expect(find.byType(RepairChosenService), findsNothing);
    });
  });
}
