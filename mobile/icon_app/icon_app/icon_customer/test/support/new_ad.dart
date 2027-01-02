import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/listing_picture.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/repositories/catalog_repository.dart';
import 'package:icon_customer/repositories/market_repository.dart';
import 'package:icon_customer/screens/post_listing/post_listing_screen.dart';
import 'package:icon_customer/screens/post_listing/post_listing_view_model.dart';
import 'package:icon_customer/screens/shop/models/home_layout_model.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/state/market_state.dart';
import 'package:icon_customer/state/store_header.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:provider/provider.dart';

import 'market.dart';
import 'product_pages.dart' show FakeAuth;
import 'seller.dart' show useFake;

/// The shop's side of an ad: what was sent, and what holds the answer back.
class FakeAds extends FakeMarket {
  final sent = <(int?, Map<String, dynamic>)>[];
  Completer<void>? hold;
  Object? refuses;

  FakeAds() : super(const []);

  @override
  Future<Map<String, dynamic>> saveListing({
    int? listingId,
    required Map<String, dynamic> body,
  }) async {
    sent.add((listingId, body));
    await hold?.future;
    if (refuses case final refuses?) throw refuses;
    return const {'id': 1};
  }
}

/// The models of the shop. An answer waits for [hold] of its question, where there
/// is one.
class FakeModels implements CatalogRepository {
  List<Map<String, dynamic>> models = [
    {'id': 7, 'display_name': 'Apple iPhone 13', 'image': null},
    {'id': 8, 'display_name': 'Apple iPhone 16', 'image': null},
  ];
  final asked = <String>[];
  final hold = <String, Completer<List<Map<String, dynamic>>>>{};
  Object? error;

  @override
  Future<List<dynamic>> fetchModels({
    required String service,
    int? brandId,
    String query = '',
  }) async {
    asked.add(query);
    if (error case final error?) throw error;
    return await hold[query]?.future ?? models;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const kerala = MarketPlace(
  lat: 9.4981,
  lng: 76.3388,
  name: 'Alappuzha',
  label: 'Alappuzha, Kerala',
  city: 'Alappuzha',
  placeId: 'p1',
);

/// A photo that was just picked. Each is another one.
ListingPhotoDraft newPhoto() => ListingPhotoDraft(bytes: marketPhoto);

/// An ad of the customer's own, with all that is known of it.
Map<String, dynamic> wholeAd([Map<String, dynamic> more = const {}]) => {
  'id': 5,
  'title': 'My phone',
  'price': 21500.0,
  'storage': '8 / 128 GB',
  'description': null,
  'lat': 9.5,
  'lng': 76.3,
  'city': 'Alappuzha',
  'place_label': 'Alappuzha, Kerala',
  'contact': {'phone': '9876543210', 'whatsapp': true},
  'condition': 'fair',
  'age': null,
  'has_bill': true,
  'has_box': false,
  'model_id': 7,
  'model': 'Apple iPhone 13',
  'images': [
    {'id': 11, 'url': 'http://shop.test/11'},
    {'id': 12, 'url': 'http://shop.test/12'},
  ],
  ...more,
};

Future<void> settleAd(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

/// What the page answered when it closed.
class AdAnswer {
  bool closed = false;
  bool? saved;
}

/// Opens the page over a first one, for a new ad or to change [listing].
Future<AdAnswer> pumpAd(
  WidgetTester tester, {
  FakeAds? ads,
  FakeModels? models,
  Map<String, dynamic>? listing,
  Map<String, dynamic> user = const {'phone': '+91 98765 43210'},
  Size size = const Size(412, 1600),
  double text = 1,
  AppColors? theme,
  AppHeaderModel? header,
  EdgeInsets inset = EdgeInsets.zero,
  double keyboard = 0,
  double ratio = 1,
}) async {
  useFake<MarketRepository>(ads ?? FakeAds());
  useFake<CatalogRepository>(models ?? FakeModels());
  resolve<StoreHeader>().value = header;
  addTearDown(() => resolve<StoreHeader>().value = null);
  ListingPicture.picture = (_) => MemoryImage(marketPhoto);
  addTearDown(ListingPicture.reset);
  tester.view.devicePixelRatio = ratio;
  tester.view.physicalSize = size * ratio;
  tester.view.viewPadding = tester.view.padding = FakeViewPadding(
    left: inset.left * ratio,
    top: inset.top * ratio,
    right: inset.right * ratio,
    bottom: inset.bottom * ratio,
  );
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard * ratio);
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  final answer = AdAnswer();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthState(FakeAuth())..user = {...user},
        ),
        ChangeNotifierProvider(create: (_) => MarketState(FakeMarket([]))),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme == null ? buildAppTheme() : buildAppTheme(theme),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                answer.saved = await openPostListing(context, listing: listing);
                answer.closed = true;
              },
              child: const Text('First page'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('First page'));
  await settleAd(tester);
  return answer;
}

/// What the page knows, for what comes from the camera, the map or the server.
PostListingViewModel adOf(WidgetTester tester) => tester
    .element(find.byType(SingleChildScrollView).first)
    .read<PostListingViewModel>();
