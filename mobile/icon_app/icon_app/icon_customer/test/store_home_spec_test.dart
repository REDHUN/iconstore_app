import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/design/icon_merchandising.dart';
import 'package:icon_customer/common/widgets/design/icon_product.dart';
import 'package:icon_customer/core/format.dart';
import 'package:icon_customer/core/theme.dart';
import 'package:icon_customer/screens/shop/models/home_layout_model.dart';
import 'package:icon_customer/theme/app_tokens.dart';

/// The Store home design spec, pinned where it is a rule rather than a value.
void main() {
  /// The three phone widths the spec names.
  const widths = [360.0, 390.0, 412.0];

  group('the tokens are the one source of the brand', () {
    test('the palette resolves to the spec, not to a second set of hexes', () {
      // AppColors is what ~200 files import. If it ever stops delegating,
      // the app has two greens and only one of them is the design's.
      expect(AppColors.primary, AppTokens.primary);
      expect(AppColors.accent, AppTokens.accent);
      expect(AppColors.background, AppTokens.background);
      expect(AppColors.border, AppTokens.border);
      expect(AppColors.textPrimary, AppTokens.text);
      expect(AppColors.textSecondary, AppTokens.textMuted);
      expect(AppColors.imageBackground, AppTokens.surface);
    });

    test('muted text clears 4.5:1 on the page ground', () {
      double lum(Color c) => c.computeLuminance();
      final ratio =
          (lum(AppTokens.background) + 0.05) /
          (lum(AppTokens.textMuted) + 0.05);
      expect(ratio, greaterThanOrEqualTo(4.5));
    });
  });

  group('a product name drops the condition it is already chipped with', () {
    test('bracketed and trailing forms go', () {
      expect(displayName('Apple iPhone 12 (Refurbished)'), 'Apple iPhone 12');
      expect(displayName('Apple iPhone 11 [New]'), 'Apple iPhone 11');
      expect(displayName('Galaxy S24 - Refurbished'), 'Galaxy S24');
      expect(displayName('Pixel 8 · Pre-Owned'), 'Pixel 8');
    });

    test('a name that only looks like a condition is left alone', () {
      // The brackets belong to the model, not to a grade.
      expect(displayName('Nothing Phone (2)'), 'Nothing Phone (2)');
      // "New" inside a word is not a condition.
      expect(
        displayName('Renewed Energy Powerbank'),
        'Renewed Energy Powerbank',
      );
      expect(displayName(null), '');
    });
  });

  group('the home layout hides what should not be merchandised', () {
    List<Map<String, dynamic>> productsOf(List<Map<String, dynamic>> raw) =>
        HomeSectionModel.fromJson({
          'id': 1,
          'type': 'product_carousel',
          'products': raw,
        }).products;

    test('a product with no photograph is dropped', () {
      final kept = productsOf([
        {'id': 1, 'name': 'Apple iPhone 15', 'image': 'https://x/a.png'},
        {'id': 2, 'name': 'Apple iPhone 14', 'image': ''},
        {'id': 3, 'name': 'Apple iPhone 13'},
        {'id': 4, 'name': 'Apple iPhone 12', 'image': 'false'},
      ]);
      expect(kept.map((p) => p['id']), [1]);
    });

    test('seed rows are dropped, real names with the letters are not', () {
      final kept = productsOf([
        for (final n in [
          'test iphone',
          'Test Product 2',
          'Dummy phone',
          'Contest Winner Edition',
          'Protest Phone X',
        ])
          {'name': n, 'image': 'https://x/a.png'},
      ]);
      expect(kept.map((p) => p['name']), [
        'Contest Winner Edition',
        'Protest Phone X',
      ]);
    });
  });

  group('nothing on the card or the strip is clipped', () {
    Future<void> pump(WidgetTester tester, double width, Widget child) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: MediaQuery(
            data: MediaQueryData(size: Size(width, 900)),
            child: Scaffold(body: child),
          ),
        ),
      );
      await tester.pump();
    }

    for (final w in widths) {
      testWidgets('two cards fit a ${w.toInt()} dp row', (tester) async {
        // The longest real name and the longest real price in the catalogue.
        await pump(
          tester,
          w,
          Row(
            children: [
              for (var i = 0; i < 2; i++)
                Expanded(
                  child: SizedBox(
                    height: IconProductCard.gridExtent,
                    child: IconProductCard(
                      product: const {
                        'id': 1,
                        'name': 'Samsung Galaxy S24 Ultra 5G (Refurbished)',
                        'price': 129999,
                        'new_price': 184999,
                        'saving_pct': 30,
                        'storage': '512 GB',
                        'phone_type_label': 'Refurbished',
                      },
                      action: IconAddToCartButton(inCart: false, onTap: _noop),
                    ),
                  ),
                ),
            ],
          ),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('the trust strip holds four facts at ${w.toInt()} dp', (
        tester,
      ) async {
        await pump(
          tester,
          w,
          const IconTrustIndicator(
            items: [
              {'icon': 'warranty', 'label': '12-month warranty'},
              {'icon': 'tested', 'label': '50+ quality checks'},
              {'icon': 'replacement', 'label': '7-day replacement'},
              {'icon': 'delivery', 'label': 'Free delivery'},
            ],
          ),
        );
        expect(tester.takeException(), isNull);
        // Two lines are allowed; a third would mean the label was cut.
        for (final label in ['12-month warranty', '50+ quality checks']) {
          final text = tester.widget<Text>(find.text(label));
          expect(text.maxLines, 2);
          expect(text.overflow, isNot(TextOverflow.ellipsis));
        }
      });
    }
  });
}

void _noop() {}
