import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/api.dart';
import 'package:icon_customer/screens/product_details/product_details_view_model.dart';
import 'package:icon_customer/screens/product_details/widgets/product_specs_card.dart';

import '../../support/product_pages.dart';

void main() {
  const main_ = 'https://example.test/main.png';
  const white = 'https://example.test/white.png';

  Future<ProductDetailsViewModel> load(FakeShop shop) async {
    final vm = ProductDetailsViewModel(productId: 7, repository: shop);
    addTearDown(vm.dispose);
    await vm.load();
    await pumpEventQueue();
    return vm;
  }

  group('photos', () {
    test('gallery says which are cut out', () async {
      final vm = await load(FakeShop(productDetail(images: [main_, white])));
      expect(vm.gallery, [
        (url: main_, large: null, cutout: true),
        (url: white, large: null, cutout: true),
      ]);
    });

    test('without gallery, images are used and none is a cut-out', () async {
      final vm = await load(FakeShop(productDetail(cutout: null)));
      expect(vm.gallery, [(url: main_, large: null, cutout: false)]);
    });

    test('the chosen variant comes before the phone', () async {
      final vm = await load(
        FakeShop(productDetail(variantImages: {12: white})),
      );
      expect(vm.gallery.single.url, main_);
      vm.pickOption(colourId, 202);
      // 12 is sold out, so picking White alone changes nothing that is in
      // stock: the choice stands and its own photo is shown.
      expect(vm.gallery.single.url, white);
      expect(vm.galleryMatchesColour, isTrue);
      expect(vm.shownIn, isNull);
    });
  });

  group('the photo that stands for a colour', () {
    test('is its own, and the same for every storage', () async {
      final vm = await load(
        FakeShop(
          productDetail(
            inStock: {11, 12, 13, 14},
            variantImages: {12: white, 14: 'https://example.test/other.png'},
          ),
        ),
      );
      expect(vm.colourPhoto(202), (url: white, large: null, cutout: true));
      vm.pickOption(storageId, 102);
      expect(vm.colourPhoto(202)?.url, white);
    });

    test('is never the photo of the phone in another colour', () async {
      final vm = await load(
        FakeShop(productDetail(variantImages: {12: white})),
      );
      expect(vm.colourPhoto(201), isNull);
    });
  });

  group('the line under a photo of another colour', () {
    test('names the colour when the photo is attached to one', () async {
      final vm = await load(
        FakeShop(productDetail(variantImages: {14: main_})),
      );
      expect(vm.shownIn, 'Shown in White');
    });

    test('otherwise says it is another', () async {
      final vm = await load(FakeShop(productDetail()));
      expect(vm.shownIn, 'Shown in another colour');
    });

    test('is not said of a phone with one colour, or with no photo', () async {
      final one = productDetail();
      ((one['attributes'] as List)[1]['values'] as List).removeLast();
      expect((await load(FakeShop(one))).shownIn, isNull);
      expect(
        (await load(FakeShop(productDetail(images: const [])))).shownIn,
        isNull,
      );
    });
  });

  group('notify me', () {
    test('is not offered where the server has no such page', () async {
      final shop = FakeShop(productDetail(inStock: {}))
        ..alertsError = noSuchPage();
      expect((await load(shop)).canAsk, isFalse);
    });

    test('is offered to a guest, and when the question got lost', () async {
      for (final e in [
        ApiException('Please log in again.', code: 'unauthorized', status: 401),
        ApiException('Cannot reach the server.', code: 'network'),
      ]) {
        final shop = FakeShop(productDetail(inStock: {}))..alertsError = e;
        expect((await load(shop)).canAsk, isTrue, reason: '$e');
      }
    });

    test('is about the combination chosen, not the phone', () async {
      final shop = FakeShop(productDetail(inStock: {}))..waiting.add(11);
      final vm = await load(shop);
      expect(vm.isWaiting, isTrue);
      vm.pickOption(storageId, 102);
      expect(vm.isWaiting, isFalse);
      expect(vm.canAsk, isTrue);
    });

    test('a phone that came back meanwhile can be bought at once', () async {
      final shop = FakeShop(productDetail(inStock: {}));
      final vm = await load(shop);
      vm.pickOption(colourId, 202);
      shop
        ..product = productDetail(inStock: {12})
        ..askError = ApiException('In stock.', code: 'in_stock', status: 400);
      expect(await vm.setAlert(true), isNotNull);
      expect(vm.inStock, isTrue);
      expect(vm.chosenNames, ['64 GB', 'White']);
    });
  });

  test('more phones are of the same condition and never this one', () async {
    final shop = FakeShop(
      productDetail(),
      others: [
        for (final id in [7, 8, 9]) {'id': id, 'name': 'Phone $id'},
      ],
    );
    final vm = await load(shop);
    expect(shop.listedType, 'new');
    expect(vm.more.map((p) => p['id']), [8, 9]);
  });

  test('a specification is split only where it is certain', () {
    const cases = {
      ('display', '6.1" Liquid Retina LCD'): ('6.1″', 'Liquid Retina LCD'),
      ('display', '6.7 inches, OLED'): ('6.7″', 'OLED'),
      ('display', 'Foldable OLED'): ('Foldable OLED', null),
      ('processor', 'A13 Bionic'): ('A13', 'Bionic'),
      ('processor', 'A18'): ('A18', null),
      ('processor', 'Snapdragon 8 Gen 3'): ('Snapdragon 8 Gen 3', null),
      ('camera', '12 MP + 12 MP'): ('12 + 12', 'megapixels'),
      ('camera', '48 MP + 12 MP (5x telephoto)'): (
        '48 + 12',
        'megapixels (5x telephoto)',
      ),
      ('camera', '48 MP + 13 MP + 10.8 MP (5x telephoto)'): (
        '48 + 13 + 10.8',
        'megapixels (5x telephoto)',
      ),
      ('camera', 'Dual 12 MP'): ('Dual 12 MP', null),
      ('battery', '3110 mAh'): ('3110', 'mAh'),
      ('battery', '5,000 mAh, 45W'): ('5,000', 'mAh 45W'),
      ('battery', 'Up to 20 hours'): ('Up to 20 hours', null),
    };
    for (final MapEntry(key: (kind, raw), value: want) in cases.entries) {
      expect(ProductSpecsCard.split(kind, raw), want, reason: raw);
    }
  });
}
