import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/common.dart';
import 'package:icon_customer/common/widgets/design/icon_product.dart';
import 'package:icon_customer/screens/shop/widgets/top_sellers.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/components.dart';

import '../../support/components.dart';
import '../../support/home_layouts.dart';

/// How large the phone is on the product cards.
///
/// A photo with a transparent background has clear room round the phone in the
/// file, so it is drawn larger than a photo whose phone reaches its edges.
Map<String, dynamic> _phone({required bool cutout, int id = 1}) => {
  ...productPayload(id: id, name: 'Apple iPhone 16', colors: sampleColours),
  'image_is_cutout': cutout,
  'card_tint': '#F1E0DF',
  'brand': 'Apple',
  'rank': id,
};

void main() {
  setUpAll(loadAppFonts);

  testWidgets('a cut-out nearly fills the coloured panel, in the middle', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      SizedBox(
        width: AppHome.shelfCard,
        height: AppHome.shelfCard / AppHome.panelAspect,
        child: const TintedPhotoPanel(
          photo: null,
          bare: true,
          tint: '#F1E0DF',
          light: null,
          soldOut: false,
        ),
      ),
    );
    final panel = tester.getRect(find.byType(TintedPhotoPanel));
    final photo = tester.getRect(find.byType(TilePicture));

    expect(photo.width, greaterThan(panel.width * 0.9));
    expect(photo.height, greaterThan(panel.height * 0.8));
    expect(photo.center, panel.center);
  });

  testWidgets('the search card gives a cut-out more room', (tester) async {
    Future<Size> photo({required bool cutout}) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 184,
          child: Builder(
            builder: (context) => SizedBox(
              height: ProductCard.extentFor(context, 184),
              child: ProductCard(product: _phone(cutout: cutout)),
            ),
          ),
        ),
      );
      expectNoOverflow(tester);
      return tester.getSize(find.byType(Image));
    }

    final plain = await photo(cutout: false);
    final cut = await photo(cutout: true);
    expect(cut.width, greaterThan(plain.width));
    expect(cut.height, greaterThan(plain.height));
  });

  for (final (width, scale) in [(154.0, 1.0), (154.0, 1.6), (184.0, 1.0)]) {
    testWidgets('the product list, a card $width wide, text $scale', (
      tester,
    ) async {
      Future<Rect> photo({required bool cutout}) async {
        await pumpComponent(
          tester,
          SizedBox(
            width: width,
            child: Builder(
              builder: (context) => SizedBox(
                height: IconProductCard.extentFor(
                  context,
                  IconProductCardStyle.standard,
                ),
                child: IconProductCard(product: _phone(cutout: cutout)),
              ),
            ),
          ),
          textScale: scale,
        );
        expectNoOverflow(tester);
        return tester.getRect(find.byType(NetImage));
      }

      final plain = await photo(cutout: false);
      final cut = await photo(cutout: true);
      final card = tester.getRect(find.byType(IconProductCard));

      expect(cut.height, greaterThan(plain.height));
      // The whole width of the card is used, but never its edge.
      expect(cut.width, greaterThan(width * 0.85));
      expect(cut.left, greaterThan(card.left));
      expect(cut.right, lessThan(card.right));
      expect(
        cut.bottom,
        lessThan(tester.getTopLeft(find.text('Apple iPhone 16')).dy),
      );
    });
  }

  testWidgets('the best seller: a larger cut-out, and the words keep theirs', (
    tester,
  ) async {
    Future<(Size, double)> leader({required bool cutout}) async {
      await pumpSection(tester, {
        'id': 9,
        'type': 'ranked_product_list',
        'title': 'Top Selling Devices',
        'config': {'limit': 5},
        'products': [_phone(cutout: cutout), _phone(cutout: cutout, id: 2)],
      });
      expectNoOverflow(tester);
      expect(find.byType(TopSellers), findsOneWidget);
      return (
        tester.getSize(find.byType(TilePicture).first),
        tester.getSize(find.text('Apple iPhone 16').first).width,
      );
    }

    final (plain, plainWords) = await leader(cutout: false);
    final (cut, words) = await leader(cutout: true);
    expect(cut.width, closeTo(plain.width * AppHome.leaderCutout, 1));
    expect(words, plainWords);
  });
}
