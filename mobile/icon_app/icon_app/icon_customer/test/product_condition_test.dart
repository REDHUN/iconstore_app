import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/animations/animated_favourite_button.dart';
import 'package:icon_customer/common/widgets/design/icon_product.dart';
import 'package:icon_customer/core/product_condition.dart';
import 'package:icon_customer/core/theme.dart';
import 'package:icon_customer/theme/app_tokens.dart';

Map<String, dynamic> _phone({
  String? phoneType,
  String? label,
  String? conditionLabel,
}) => {
  'id': 1,
  'name': 'Galaxy S24',
  'price': 54999,
  'storage': '256 GB',
  'phone_type': ?phoneType,
  'phone_type_label': ?label,
  'condition_label': ?conditionLabel,
};

Future<void> _pumpCard(
  WidgetTester tester,
  Map<String, dynamic> product, {
  ValueChanged<bool>? onWishlist,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 180,
            height: IconProductCard.gridExtent,
            child: IconProductCard(
              product: product,
              onWishlist: onWishlist,
              onTap: () {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// The fill behind the condition chip, found by the words it carries.
Color _chipFill(WidgetTester tester, String label) {
  final container = tester.widget<Container>(
    find.ancestor(of: find.text(label), matching: find.byType(Container)).first,
  );
  return (container.decoration! as BoxDecoration).color!;
}

void main() {
  group('ProductCondition', () {
    test('renewed is matched before new, however the label is spelled', () {
      // The whole reason this type exists: "iCON Re-new-ed" contains "new", so
      // a substring test for "new" alone painted the store's own refurbished
      // programme with the Brand New chip.
      expect(
        ProductCondition.fromText('refurbished'),
        ProductCondition.renewed,
      );
      expect(
        ProductCondition.fromText(null, fallback: 'iCON Renewed'),
        ProductCondition.renewed,
      );
      expect(
        ProductCondition.fromText(null, fallback: 'Renewed'),
        ProductCondition.renewed,
      );
      expect(
        ProductCondition.fromText(null, fallback: 'Certified Refurbished'),
        ProductCondition.renewed,
      );
    });

    test('the three server phone types map to the three conditions', () {
      expect(ProductCondition.fromText('new'), ProductCondition.brandNew);
      expect(
        ProductCondition.fromText('refurbished'),
        ProductCondition.renewed,
      );
      expect(ProductCondition.fromText('used'), ProductCondition.preOwned);
    });

    test('phone_type wins over a label that disagrees with it', () {
      // The label is storefront copy and the back office can change it; the
      // type is the fact.
      expect(
        ProductCondition.of(
          _phone(phoneType: 'refurbished', label: 'Brand New'),
        ),
        ProductCondition.renewed,
      );
    });

    test('a marketplace listing with only a grade still resolves', () {
      expect(
        ProductCondition.of(_phone(conditionLabel: 'Good')),
        ProductCondition.preOwned,
      );
      expect(
        ProductCondition.of(_phone(conditionLabel: 'Refurbished')),
        ProductCondition.renewed,
      );
    });

    test('nothing at all is pre-owned rather than a crash', () {
      expect(ProductCondition.of(_phone()), ProductCondition.preOwned);
      expect(ProductCondition.fromText('false'), ProductCondition.preOwned);
    });

    test('each condition owns a different chip colour', () {
      final fills = {for (final c in ProductCondition.values) c.chipBackground};
      final inks = {for (final c in ProductCondition.values) c.chipForeground};
      expect(fills.length, 3, reason: 'two conditions share a fill');
      expect(inks.length, 3, reason: 'two conditions share a text colour');
    });

    test('each condition owns a different glyph, so colour is not alone', () {
      final glyphs = {for (final c in ProductCondition.values) c.glyph};
      expect(glyphs.length, 3);
    });
  });

  group('the condition chip on a product card', () {
    testWidgets('iCON Renewed is not painted as Brand New', (tester) async {
      await _pumpCard(
        tester,
        _phone(phoneType: 'refurbished', label: 'iCON Renewed'),
      );
      expect(
        _chipFill(tester, 'iCON Renewed'),
        AppTokens.chipRenewedBackground,
      );
      expect(
        _chipFill(tester, 'iCON Renewed'),
        isNot(AppTokens.chipNewBackground),
      );
    });

    testWidgets('Brand New keeps the green tint', (tester) async {
      await _pumpCard(tester, _phone(phoneType: 'new', label: 'Brand New'));
      expect(_chipFill(tester, 'Brand New'), AppTokens.chipNewBackground);
    });

    testWidgets('Pre-Owned keeps the grey', (tester) async {
      await _pumpCard(tester, _phone(phoneType: 'used', label: 'Pre-Owned'));
      expect(_chipFill(tester, 'Pre-Owned'), AppTokens.chipUsedBackground);
    });

    testWidgets('all three conditions differ on screen', (tester) async {
      final seen = <Color>[];
      for (final (type, label) in const [
        ('new', 'Brand New'),
        ('refurbished', 'iCON Renewed'),
        ('used', 'Pre-Owned'),
      ]) {
        await _pumpCard(tester, _phone(phoneType: type, label: label));
        seen.add(_chipFill(tester, label));
      }
      expect(seen.toSet().length, 3);
    });
  });

  group('touch targets on a product card', () {
    testWidgets('the heart occupies a full 48dp of touch area', (tester) async {
      await _pumpCard(tester, _phone(phoneType: 'new'), onWishlist: (_) {});
      // Flutter will not hit-test outside a render box, so the target has to
      // *be* this big; the painted circle is still 32, centred inside it.
      expect(
        tester.getSize(find.byType(AnimatedFavouriteButton)),
        const Size(48, 48),
      );
    });

    testWidgets('a tap 20dp off the heart centre still favourites', (
      tester,
    ) async {
      bool? got;
      await _pumpCard(
        tester,
        _phone(phoneType: 'new'),
        onWishlist: (v) => got = v,
      );

      final box = tester.getRect(find.byType(AnimatedFavouriteButton));
      // 20dp below centre is well outside the 32dp painted circle (radius 16)
      // and inside the 48dp box.
      await tester.tapAt(Offset(box.center.dx, box.center.dy + 20));
      await tester.pump();

      expect(
        got,
        isTrue,
        reason: 'the heart accepts no tap outside its painted circle',
      );
    });

    testWidgets('the heart tells a screen reader what it does', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpCard(tester, _phone(phoneType: 'new'), onWishlist: (_) {});

      expect(find.bySemanticsLabel('Save to wishlist'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('the add-to-cart button accepts a tap across its whole target', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: Center(
              child: IconAddToCartButton(inCart: false, onTap: () => taps++),
            ),
          ),
        ),
      );

      final button = find.byType(IconAddToCartButton);
      // Painted at 40, tapped at 48: the card's own height now accounts for it,
      // so the extra 8dp does not come out of the product photo.
      expect(tester.getSize(button), Size(IconSize.minTap, IconSize.minTap));

      final rect = tester.getRect(button);
      // 23dp off centre: outside the 40dp paint, inside the 48dp target.
      await tester.tapAt(Offset(rect.center.dx, rect.center.dy + 23));
      await tester.pump();

      expect(
        taps,
        1,
        reason: 'the add-to-cart target is smaller than IconSize.minTap',
      );
    });
  });
}
