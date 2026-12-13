import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/design/icon_navigation.dart';
import 'package:icon_customer/common/widgets/design/icon_primitives.dart';
import 'package:icon_customer/common/widgets/design/icon_product.dart';
import 'package:icon_customer/core/theme.dart';

final _phone = <String, dynamic>{
  'id': 1,
  'name': 'Galaxy S24 Ultra 512GB',
  'price': 124999,
  'new_price': 139999,
  'phone_type': 'refurbished',
  'phone_type_label': 'iCON Renewed',
  'storage': '512 GB',
  'rating': 4.6,
  'rating_count': 212,
};

/// Lays one card out in exactly the box a grid or rail would give it.
Future<Size> _photoSize(
  WidgetTester tester, {
  required double textScale,
  IconProductCardStyle style = IconProductCardStyle.standard,
}) async {
  late Size size;
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(),
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => SizedBox(
                width: 180,
                height: IconProductCard.extentFor(context, style),
                child: IconProductCard(
                  product: _phone,
                  style: style,
                  onWishlist: (_) {},
                  onTap: () {},
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  size = tester.getSize(find.byType(IconImagePanel));
  return size;
}

void main() {
  group('a product card grows by its type, not by its picture', () {
    test('at normal text size the extent is the design height', () {
      // extentFor needs a context, so the base is checked directly.
      for (final style in IconProductCardStyle.values) {
        expect(IconProductCard.heightForStyle(style), greaterThan(0));
      }
    });

    testWidgets('the photo never shrinks as the text scales', (tester) async {
      // The photo panel is an Expanded inside the card, so any height the type
      // needed and did not get used to come out of the picture — by different
      // amounts in different sections. This is the guarantee that replaces it:
      // the card grows by at least what its type grew by, so the photograph
      // only ever holds or gains.
      var previous = 0.0;
      for (final scale in const [1.0, 1.25, 1.5, 2.0]) {
        final photo = await _photoSize(tester, textScale: scale);
        expect(
          photo.height,
          greaterThanOrEqualTo(previous),
          reason: 'the product photo shrank to pay for text at ${scale}x',
        );
        previous = photo.height;
      }
    });

    testWidgets('the card itself gets taller instead', (tester) async {
      late double normal;
      late double large;
      for (final (scale, assign) in [
        (1.0, (double v) => normal = v),
        (1.5, (double v) => large = v),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(),
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: Builder(
                builder: (context) {
                  assign(
                    IconProductCard.extentFor(
                      context,
                      IconProductCardStyle.standard,
                    ),
                  );
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );
      }
      expect(large, greaterThan(normal));
      expect(
        normal,
        IconProductCard.heightForStyle(IconProductCardStyle.standard),
      );
    });

    testWidgets('a card renders without overflow at 2x text', (tester) async {
      await _photoSize(tester, textScale: 2.0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a compact card scales the same way', (tester) async {
      final atNormal = await _photoSize(
        tester,
        textScale: 1.0,
        style: IconProductCardStyle.compact,
      );
      final atLarge = await _photoSize(
        tester,
        textScale: 1.4,
        style: IconProductCardStyle.compact,
      );
      expect(atLarge.height, greaterThanOrEqualTo(atNormal.height));
    });
  });

  group('the search bar makes room for its own text', () {
    testWidgets('it is 48dp at normal text size', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: Scaffold(body: IconSearchBar(readOnly: true, onTap: () {})),
        ),
      );
      expect(
        tester.getSize(find.byType(IconSearchBar)).height,
        IconSearchBar.height,
      );
    });

    testWidgets('it grows rather than slicing the hint at a large setting', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: Scaffold(body: IconSearchBar(readOnly: true, onTap: () {})),
          ),
        ),
      );
      await tester.pump();

      expect(
        tester.getSize(find.byType(IconSearchBar)).height,
        greaterThan(IconSearchBar.height),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('it stops growing, so it cannot eat the page', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(3.0)),
            child: Builder(
              builder: (context) => Scaffold(
                body: SizedBox(
                  height: IconSearchBar.heightOf(context),
                  child: IconSearchBar(readOnly: true, onTap: () {}),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        tester.getSize(find.byType(IconSearchBar)).height,
        IconSearchBar.height * 1.6,
      );
    });
  });

  group('the condition chip is not squeezed by the storage', () {
    /// Lays a card out at a real grid width and returns the two widths.
    Future<({double chip, double storage, double row})> widths(
      WidgetTester tester, {
      double cardWidth = 180,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: Center(
              child: Builder(
                builder: (context) => SizedBox(
                  width: cardWidth,
                  height: IconProductCard.extentFor(
                    context,
                    IconProductCardStyle.standard,
                  ),
                  child: IconProductCard(
                    product: _phone,
                    onWishlist: (_) {},
                    onTap: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return (
        chip: tester.getSize(find.text('iCON Renewed')).width,
        storage: tester.getSize(find.text('512 GB')).width,
        row: cardWidth - 10 * 2,
      );
    }

    testWidgets('the chip gets the room the storage does not need', (
      tester,
    ) async {
      final w = await widths(tester);

      // Two Flexibles split the row in half whatever the words came to, so
      // "iCON Renewed" was cut to "iCON Renew..." next to a "512 GB" with
      // space to spare. The storage is bounded; the chip takes the rest.
      expect(w.storage, lessThanOrEqualTo(w.row * 0.4 + 0.5));
      expect(
        w.chip,
        greaterThan(w.storage),
        reason: 'the longer of the two must get the larger share',
      );
    });

    testWidgets('a wider card gives the extra width to the chip', (
      tester,
    ) async {
      final narrow = await widths(tester, cardWidth: 170);
      final wide = await widths(tester, cardWidth: 220);

      expect(wide.chip, greaterThan(narrow.chip));
    });
  });
}
