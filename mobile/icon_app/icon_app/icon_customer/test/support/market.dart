import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/listing_picture.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/repositories/auth_repository.dart';
import 'package:icon_customer/repositories/market_repository.dart';
import 'package:icon_customer/screens/market/market_view_model.dart';
import 'package:icon_customer/screens/market/widgets/browse_tab.dart';
import 'package:icon_customer/screens/my_listings/my_listings_view_model.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/state/market_state.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:provider/provider.dart';

/// Any small picture.
final marketPhoto = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAAEUlEQVR42mPYsGELVsQwt'
  'CQA9sWFAfnRIKcAAAAASUVORK5CYII=',
);

const alappuzha = MarketPlace(lat: 9.4981, lng: 76.3388, name: 'Near you');

/// An ad as the server sends it.
Map<String, dynamic> ad(int id, [Map<String, dynamic> more = const {}]) => {
  'id': id,
  'title': 'Phone $id',
  'price': 20000 + id,
  'condition': 'good',
  'condition_label': 'Good',
  'city': 'Alappuzha',
  'storage': '',
  'brand': 'Apple',
  'image': 'http://shop.test/$id',
  'image_count': 1,
  'state': 'active',
  'is_mine': false,
  'is_inspected': false,
  'is_saved': false,
  'has_bill': false,
  'has_box': false,
  ...more,
};

/// An ad that is on the map, [north] and [east] of Alappuzha in degrees.
Map<String, dynamic> adAt(
  int id,
  double north,
  double east, [
  Map<String, dynamic> more = const {},
]) => ad(id, {'lat': 9.4981 + north, 'lng': 76.3388 + east, ...more});

/// The shop's answers, and what it was asked.
class FakeMarket implements MarketRepository {
  List<Map<String, dynamic>> ads;
  List<Map<String, dynamic>> mine = const [];
  bool more = false;
  Object? fails;

  /// What the server says about the seller. Empty is a server that says nothing.
  Map<String, dynamic> summary = const {};

  /// What was asked about the customer's own ads: "renew 3", "sold 3". While
  /// [wait] is set the server does not answer.
  final changes = <String>[];
  Completer<void>? wait;
  final asked = <Map<String, dynamic>>[];

  FakeMarket(this.ads);

  Map<String, dynamic> get lastAsked => asked.last;

  @override
  bool get hasAuthToken => false;

  @override
  Future<Map<String, dynamic>> fetchListings(Map<String, dynamic> query) async {
    asked.add(query);
    if (fails != null) throw fails!;
    return {
      'items': ads,
      'has_more': more,
      'brands': [
        {'id': 1, 'name': 'Apple'},
        {'id': 2, 'name': 'Samsung'},
      ],
    };
  }

  @override
  Future<List<dynamic>> fetchMyListings() async {
    if (fails != null) throw fails!;
    return mine;
  }

  @override
  Future<Map<String, dynamic>> fetchProfileSummary() async => summary;

  @override
  Future<Map<String, dynamic>> renewListing(int listingId) =>
      _change('renew $listingId');

  @override
  Future<Map<String, dynamic>> updateListingStatus(
    int listingId,
    String state,
  ) => _change('$state $listingId');

  Future<Map<String, dynamic>> _change(String what) async {
    changes.add(what);
    await wait?.future;
    if (fails != null) throw fails!;
    return const {};
  }

  @override
  Future<Map<String, dynamic>> fetchThreads() async => {'items': const []};

  @override
  Future<Map<String, dynamic>> createSavedSearch(
    Map<String, dynamic> body,
  ) async {
    if (fails != null) throw fails!;
    return {'id': 1, 'name': 'Apple near you'};
  }

  @override
  Future<void> saveScope(
    Map<String, dynamic>? placeJson,
    double radiusKm,
  ) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName}');
}

class _FakeAuth implements AuthRepository {
  @override
  final bool hasToken;

  _FakeAuth(this.hasToken);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName}');
}

/// The Marketplace page by itself, with [shop] behind it.
Future<({BrowseListingsViewModel page, MarketState market})> pumpMarket(
  WidgetTester tester,
  FakeMarket shop, {
  double width = 412,
  double height = 915,
  double textScale = 1,
  bool reducedMotion = false,
  bool loggedIn = false,
  MarketPlace? place = alappuzha,
}) async {
  setupDependencies();
  ListingPicture.picture = (_) => MemoryImage(marketPhoto);
  addTearDown(ListingPicture.reset);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
  addTearDown(tester.view.reset);

  final market = MarketState(shop)..place = place;
  final page = BrowseListingsViewModel(marketState: market, repository: shop);
  final auth = AuthState(_FakeAuth(loggedIn));
  final mine = MyListingsViewModel(authState: auth, repository: shop);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => auth),
        ChangeNotifierProvider(create: (_) => market),
        ChangeNotifierProvider(create: (_) => page),
        ChangeNotifierProvider(create: (_) => mine),
      ],
      child: MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: reducedMotion,
            ),
            child: Scaffold(
              body: BrowseTab(
                onOpenChats: () {},
                onPostAd: () {},
                tabs: (open: 1, onSelect: (_) {}),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  if (loggedIn) await mine.load();
  await page.load(reset: true);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  return (page: page, market: market);
}
