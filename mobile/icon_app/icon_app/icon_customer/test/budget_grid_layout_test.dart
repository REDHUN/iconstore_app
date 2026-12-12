import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/theme.dart';
import 'package:icon_customer/screens/shop/models/home_layout_model.dart';
import 'package:icon_customer/screens/shop/widgets/budget_grid.dart';

/// A budget tile is sized by the section's aspect ratio, which knows nothing
/// about how long the labels are or how big the user's text is. Three columns
/// on a narrow phone leave a tile around 110 dp wide, which is not enough for
/// "Under ₹20,000" on one line — the label wrapped, and the arrow row it was
/// stacked against was pushed ten pixels off the bottom of every tile in the
/// section.
///
/// These pin the fix: the label takes the room that is left and ellipsises
/// inside it, and the tiles grow taller when the text size setting does.
void main() {
  /// The real section payload: the admin's six price bands, three up.
  HomeSectionModel section() => HomeSectionModel.fromJson({
    'id': 7,
    'type': 'budget_grid',
    'sequence': 60,
    'title': 'Shop by Budget',
    'subtitle': 'Find a phone that fits your price range',
    'config': {'columns': 3, 'aspect_ratio': 1.45},
    'items': [
      for (final (band, blurb) in [
        ('Under ₹10,000', 'Essential picks'),
        ('Under ₹15,000', 'Best value'),
        ('Under ₹20,000', '5G ready'),
        ('Under ₹30,000', 'Power users'),
        ('Under ₹50,000', 'Pro cameras'),
        ('Above ₹50,000', 'Ultra flagships'),
      ])
        {
          'title': band,
          'subtitle': blurb,
          'action': {'type': 'price_range', 'title': band},
        },
    ],
  });

  Future<void> pump(
    WidgetTester tester, {
    required Size size,
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              child: BudgetGridSection(section: section(), onAction: (_) {}),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('three bands across a narrow phone do not overflow their tiles', (
    tester,
  ) async {
    await pump(tester, size: const Size(360, 780));
    expect(tester.takeException(), isNull);
    expect(find.text('Under ₹20,000'), findsOneWidget);
    expect(find.text('5G ready'), findsOneWidget);
  });

  testWidgets('the smallest phone we support still fits the bands', (
    tester,
  ) async {
    await pump(tester, size: const Size(320, 640));
    expect(tester.takeException(), isNull);
  });

  testWidgets('tiles grow rather than clip when text is scaled up', (
    tester,
  ) async {
    await pump(tester, size: const Size(360, 780), textScale: 1.6);
    expect(tester.takeException(), isNull);
  });
}
