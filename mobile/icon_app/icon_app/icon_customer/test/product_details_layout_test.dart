import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/theme.dart';
import 'package:icon_customer/screens/product_details/widgets/product_included_tiles.dart';
import 'package:icon_customer/screens/product_details/widgets/product_options_card.dart';
import 'package:icon_customer/screens/product_details/widgets/product_specs_card.dart';
import 'package:icon_customer/screens/product_details/widgets/product_summary.dart';

/// The product page rebuilt to the reference design: price line with the
/// saving spelled out, one trust card, one options card, and a specs card
/// that promotes four specs and hides the rest.
///
/// The page is a stack of cards whose contents come from the catalogue, so
/// the widths it has to survive are not hypothetical: a long device name, a
/// four-up trust grid and a row of storage chips all compete for the same
/// 360 dp on the narrowest phone the app supports.
void main() {
  const product = <String, dynamic>{
    'id': 1,
    'name': 'Apple iPhone 11 (Refurbished)',
    'phone_type_label': 'Refurbished',
    'new_price': 64900,
    'warranty_months': 6,
    'battery_health': '85%+',
  };

  const attributes = [
    {
      'id': 1,
      'name': 'Condition',
      'values': [
        {'id': 11, 'name': 'Fair'},
        {'id': 12, 'name': 'Good'},
        {'id': 13, 'name': 'Excellent'},
      ],
    },
    {
      'id': 2,
      'name': 'Storage',
      'values': [
        {'id': 21, 'name': '64 GB'},
        {'id': 22, 'name': '128 GB', 'price_extra': 4000},
      ],
    },
    {
      'id': 3,
      'name': 'Colour',
      'values': [
        {'id': 31, 'name': 'Black', 'color': '#111111'},
        {'id': 32, 'name': 'White', 'color': '#F2F2F0'},
        {'id': 33, 'name': 'Purple', 'color': '#C9B6E4'},
      ],
    },
  ];

  const specs = {
    'display': '6.1" Liquid Retina',
    'processor': 'A13 Bionic',
    'camera': '12 + 12 MP',
    'battery': '3110 mAh',
    'os': 'iOS 17',
    'sim': 'Dual nano-SIM',
  };

  /// Everything below the hero, in page order, at a given width.
  Future<void> pumpPage(
    WidgetTester tester, {
    required double width,
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = Size(width * 3, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ProductSummary(
                    product: product,
                    price: 22599,
                    savingPct: 65,
                    chosenNames: ['Excellent', '128 GB', 'Black'],
                  ),
                  const SizedBox(height: 16),
                  ProductOptionsCard(
                    attributes: attributes,
                    chosen: const {1: 13, 2: 22, 3: 31},
                    isAvailable: (attr, value) => value != 11,
                    onSelect: (_, _) {},
                  ),
                  const SizedBox(height: 12),
                  const ProductSpecsCard(specs: specs),
                  const SizedBox(height: 12),
                  const ProductIncludedTiles(
                    warrantyMonths: 6,
                    batteryHealth: '85%+',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('the page holds together at every width it ships on', () {
    for (final width in [360.0, 390.0, 412.0]) {
      testWidgets('nothing overflows at $width dp', (tester) async {
        await pumpPage(tester, width: width);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('nor at 1.6x text on the narrowest phone', (tester) async {
      await pumpPage(tester, width: 360, textScale: 1.6);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('the saving is stated as money, not only as a percentage', (
    tester,
  ) async {
    await pumpPage(tester, width: 390);
    // 64,900 - 22,599. The percentage still rides on the photo above; here
    // the buyer is told what the discount is worth to them.
    expect(find.text('You save ₹42,301'), findsOneWidget);
    expect(find.text('₹22,599'), findsOneWidget);
    expect(find.text('₹64,900'), findsOneWidget);
    expect(find.textContaining('Save 65%'), findsNothing);
  });

  testWidgets('the condition stripped from the name is not shown twice', (
    tester,
  ) async {
    await pumpPage(tester, width: 390);
    expect(find.text('Apple iPhone 11'), findsOneWidget);
    expect(find.text('Apple iPhone 11 (Refurbished)'), findsNothing);
    // It survives as the type chip, which is where it belongs.
    expect(find.text('Refurbished'), findsOneWidget);
  });

  testWidgets('the trust card names all four promises in full', (
    tester,
  ) async {
    await pumpPage(tester, width: 360);
    for (final promise in [
      '6-month warranty',
      '7-day replacement',
      'Free delivery',
      '85%+ battery health',
    ]) {
      final text = tester.widget<Text>(find.text(promise));
      expect(text.overflow, isNot(TextOverflow.ellipsis), reason: promise);
    }
  });

  testWidgets('an option that cannot be had says so on the chip', (
    tester,
  ) async {
    await pumpPage(tester, width: 390);
    // Value 11 ("Fair") is the one the stub reports as unavailable.
    expect(find.text('Sold out'), findsOneWidget);
    // And an option that costs more states the difference.
    expect(find.text('+₹4,000'), findsOneWidget);
  });

  testWidgets('every option block starts on the same left edge', (
    tester,
  ) async {
    await pumpPage(tester, width: 390);

    // The left edge of a chip, not of the label inside it: labels are
    // centred in chips of differing widths, so they are no guide.
    double chipLeft(String label) => tester
        .getTopLeft(
          find
              .ancestor(
                of: find.text(label),
                matching: find.byType(Material),
              )
              .first,
        )
        .dx;

    // The card's Column defaults to centring its children, which shrink-wraps
    // a two-chip row to the middle and drags its heading along with it.
    final left = tester.getTopLeft(find.text('Condition')).dx;
    expect(tester.getTopLeft(find.text('Storage')).dx, left);
    // Colour's heading is a Text.rich — it names the chosen swatch — so it
    // is matched on its content rather than as a whole string.
    expect(tester.getTopLeft(find.textContaining('Colour')).dx, left);
    for (final first in ['Fair', '64 GB', 'Black']) {
      expect(chipLeft(first), left, reason: first);
    }
  });

  testWidgets('specs promote the four that get compared and hide the rest', (
    tester,
  ) async {
    await pumpPage(tester, width: 390);
    expect(find.text('6.1" Liquid Retina'), findsOneWidget);
    expect(find.text('A13 Bionic'), findsOneWidget);
    expect(find.text('12 + 12 MP'), findsOneWidget);
    expect(find.text('3110 mAh'), findsOneWidget);
    // The long tail is behind the expander, not padding out the page.
    expect(find.text('iOS 17'), findsNothing);
    expect(find.text('Dual nano-SIM'), findsNothing);

    // The expander sits below the fold on a 390 dp phone.
    await tester.ensureVisible(find.text('All specifications'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All specifications'));
    await tester.pumpAndSettle();
    expect(find.text('iOS 17'), findsOneWidget);
    expect(find.text('Dual nano-SIM'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
