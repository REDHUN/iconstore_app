import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/listing_picture.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/repositories/market_repository.dart';
import 'package:icon_customer/screens/listing_details/listing_details_screen.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/state/market_state.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:provider/provider.dart';

import 'login.dart' show FakeLogin;
import 'market.dart' show ad, marketPhoto;

/// A phone in the middle of a clear ground, as the catalogue has them.
final cataloguePhoto = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAYAAADgdz34AAAAMElEQVR42mNgGAUDDRgJKRCR'
  's/mPT/7NoyN4zWCitQ9GLRi1YNSCUQtGLRgFwwMAAA52BCAjCSulAAAAAElFTkSuQmCC',
);

const catalogue = 'http://shop.test/clear';
const sellers = 'http://shop.test/photo';

List<Map<String, dynamic>> photosOf(List<String> urls) => [
  for (final (i, url) in urls.indexed) {'id': i, 'url': url},
];

/// One ad with everything filled in, as the server sends it to its page.
Map<String, dynamic> fullAd([Map<String, dynamic> more = const {}]) => ad(1, {
  'title': 'iPhone 13, 128 GB, Midnight',
  'price': 28000,
  'storage': '128 GB',
  'model': 'Apple iPhone 13',
  'age': '2 to 3 years',
  'has_bill': true,
  'has_box': true,
  'description': 'Never repaired.',
  'place_label': 'Alappuzha, Kerala, India',
  'images': photosOf([catalogue]),
  'seller': {
    'name': 'Anu',
    'member_since': '2026-12-26 20:27:03',
    'active_listings': 4,
  },
  'contact': null,
  'view_count': null,
  'favourite_count': 3,
  'contact_count': null,
  ...more,
});

const myOwn = {'is_mine': true, 'view_count': 128, 'contact_count': 6};

/// The server behind the page, and what it was asked to change.
class FakeListing implements MarketRepository {
  Map<String, dynamic> listing;
  Object? fails;
  final asked = <String>[];

  FakeListing(this.listing);

  @override
  bool get hasAuthToken => false;

  @override
  Future<Map<String, dynamic>> fetchListingDetail(int listingId) async {
    if (fails case final error?) throw error;
    return listing;
  }

  @override
  Future<Map<String, dynamic>> updateListingStatus(
    int listingId,
    String state,
  ) async {
    asked.add(state);
    return listing = {...listing, 'state': state};
  }

  @override
  Future<void> reportListing(int listingId, String reason) async =>
      asked.add(reason);

  @override
  Future<bool> toggleSaved(int listingId, bool wantSaved) async {
    asked.add('saved $wantSaved');
    return wantSaved;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName}');
}

/// The page of [listing], once the ad and its first photo are there.
Future<FakeListing> pumpListing(
  WidgetTester tester,
  Map<String, dynamic> listing, {
  Size size = const Size(412, 915),
  double text = 1,
  double clock = 0,
  bool loggedIn = false,
  Object? fails,
}) async {
  setupDependencies();
  final shop = FakeListing(listing)..fails = fails;
  if (sl.isRegistered<MarketRepository>()) sl.unregister<MarketRepository>();
  sl.registerSingleton<MarketRepository>(shop);
  final login = FakeLogin();
  if (loggedIn) await login.saveToken('a');
  ListingPicture.picture = (url) =>
      MemoryImage(url == catalogue ? cataloguePhoto : marketPhoto);
  addTearDown(ListingPicture.reset);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = FakeViewPadding(top: clock);
  tester.view.viewPadding = FakeViewPadding(top: clock);
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthState(login)),
        ChangeNotifierProvider(create: (_) => MarketState(shop)),
      ],
      child: MaterialApp(
        theme: buildAppTheme(),
        home: const ListingScreen(listingId: 1),
      ),
    ),
  );
  await tester.pump();
  final photos = (listing['images'] as List?) ?? const [];
  if (photos.isNotEmpty && fails == null) {
    await waitForPhoto(tester, '${photos.first['url']}');
  }
  await tester.pump(const Duration(seconds: 1));
  return shop;
}

/// Reading a picture takes real time.
Future<void> waitForPhoto(WidgetTester tester, String url) async {
  for (var i = 0; i < 100 && ListingPicture.knownShape(url) == null; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump();
  }
  expect(ListingPicture.knownShape(url), isNotNull);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}
