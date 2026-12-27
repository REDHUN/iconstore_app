import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/listing_picture.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/repositories/account_repository.dart';
import 'package:icon_customer/repositories/catalog_repository.dart';
import 'package:icon_customer/repositories/sell_repository.dart';
import 'package:icon_customer/screens/shop/models/home_layout_model.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/state/cart_state.dart';
import 'package:icon_customer/state/store_header.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:provider/provider.dart';

import 'market.dart' show marketPhoto;
import 'product_pages.dart' show FakeAuth;
import 'seller.dart' show useFake;

/// A phone in a list, as the server sends it.
Map<String, dynamic> phone(
  int id,
  String name, {
  num? upTo = 67000,
  String series = 'iPhone 16',
}) => {
  'id': id,
  'display_name': name,
  'series': series,
  'image': null,
  'max_buyback_price': ?upTo,
};

/// The brands and the phones that can be sold, and what was asked for.
class FakePhones implements CatalogRepository {
  List<String> brands = ['Apple', 'Samsung', 'OnePlus', 'Xiaomi'];
  List<Map<String, dynamic>> popular = [];
  List<Map<String, dynamic>> models = [
    phone(1, 'Apple iPhone 16 Pro Max', upTo: 118000),
    phone(3, 'Apple iPhone 15', series: 'iPhone 15'),
    phone(4, 'Apple iPhone 14', series: 'iPhone 14', upTo: null),
    phone(5, 'Apple iPhone 14 Plus', series: 'iPhone 14', upTo: 0),
  ];
  final asked = <(int?, String)>[];

  /// The server sends false for hours that have not been filled in.
  List<Map<String, dynamic>> stores = [
    {
      'id': 1,
      'name': 'iCON Alappuzha',
      'address': 'Mullakkal Road, Alappuzha',
      'opening_hours': false,
    },
    {
      'id': 2,
      'name': 'iCON Kochi',
      'address': 'MG Road, Kochi',
      'opening_hours': '10 AM - 8 PM',
    },
  ];

  @override
  Future<List<dynamic>> fetchStores(String service) async => stores;

  @override
  Future<List<dynamic>> fetchBrands(String service) async => [
    for (final (i, name) in brands.indexed)
      {'id': i + 1, 'name': name, 'logo': null},
  ];

  @override
  Future<List<dynamic>> fetchPopularSellModels() async => popular;

  @override
  Future<List<dynamic>> fetchModels({
    required String service,
    int? brandId,
    String query = '',
  }) async {
    asked.add((brandId, query));
    return models;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, dynamic> question(
  int id,
  String words,
  List<String> answers, {
  String type = 'single',
  Object? help = false,
}) => {
  'id': id,
  'question': words,
  'help': help,
  'type': type,
  'options': [
    for (final (i, name) in answers.indexed)
      {'id': id * 10 + i, 'name': name, 'effect': 'neutral'},
  ],
};

/// One phone with its storages and questions, and what was asked for.
class FakeSell implements SellRepository {
  Map<String, dynamic> model = {
    'id': 3,
    'display_name': 'Apple iPhone 15',
    'brand': {'id': 1, 'name': 'Apple'},
    'image': null,
    'variants': [
      {'id': 31, 'name': '128 GB', 'storage': '128 GB', 'max_price': 30000},
      {'id': 32, 'name': '256 GB', 'storage': '256 GB', 'max_price': 34000},
    ],
  };
  List<Map<String, dynamic>> questions = [
    question(1, 'Can you make calls?', ['Yes', 'No']),
    question(2, 'How old is it?', ['Below 3 months', '3-6 months', 'Older']),
    question(3, 'What is wrong with it?', [
      'Speaker',
      'Camera',
      'Charging port',
    ], type: 'multi'),
  ];

  /// What the shop pays, and each part of it.
  Map<String, dynamic> quote = {'price': 28500, 'breakdown': const []};
  Object? error;

  /// The storage and the answers a price was asked for.
  final priced = <(int, List<int>)>[];

  /// The bookings that were sent, and what holds the answer to one back.
  final sent = <Map<String, dynamic>>[];
  Completer<void>? hold;

  @override
  Future<Map<String, dynamic>> createSellRequest(
    Map<String, dynamic> body,
  ) async {
    sent.add(body);
    await hold?.future;
    return {'id': 1};
  }

  @override
  Future<Map<String, dynamic>> fetchModelDetail(int modelId) async {
    if (error case final e?) throw e;
    return model;
  }

  @override
  Future<List<dynamic>> fetchQuestions(int modelId) async {
    if (error case final e?) throw e;
    return questions;
  }

  @override
  Future<Map<String, dynamic>> calculateQuote({
    required int variantId,
    required List<int> optionIds,
  }) async {
    priced.add((variantId, optionIds));
    return quote;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A request as the server sends it, right after it was booked.
Map<String, dynamic> sellRequest([Map<String, dynamic> more = const {}]) => {
  'id': 1,
  'name': 'SELL/2026/00001',
  'state': 'new',
  'state_label': 'Pickup Requested',
  'device': 'Apple iPhone 16e (128 GB)',
  'image': null,
  'quoted_price': 15390,
  'final_price': 0,
  'service_mode': 'pickup',
  'pickup_date': '2026-12-28',
  'pickup_slot_label': '09:00 AM - 12:00 PM',
  'store': null,
  'address': {
    'street': 'Kalasiveli',
    'street2': 'Panthezham Road',
    'city': 'Muhamma',
    'zip': '688525',
  },
  'payout_method': 'upi',
  'upi_id': false,
  'payout_reference': false,
  'can_cancel': true,
  ...more,
};

/// The shop's side of one request.
class FakeRequests implements AccountRepository {
  Map<String, dynamic> request;
  Object? error;
  int cancelled = 0;

  FakeRequests(this.request);

  @override
  Future<Map<String, dynamic>> fetchSellRequest(int id) async {
    if (error case final e?) throw e;
    return request;
  }

  @override
  Future<void> cancelSellRequest(int id) async {
    cancelled++;
    request = {
      ...request,
      'state': 'cancel',
      'state_label': 'Cancelled',
      'can_cancel': false,
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Not `pumpAndSettle`: the picture of an empty page floats for ever.
Future<void> settleSell(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

/// [page] as the first of the app, or with [opened] over a first page. Gives the
/// cart back.
Future<CartState> pumpSell(
  WidgetTester tester,
  Widget page, {
  FakePhones? phones,
  FakeSell? sell,
  FakeRequests? requests,
  Map<String, dynamic> user = const {},
  AppHeaderModel? header,
  List<CartItem> items = const [],
  bool opened = false,
  Size size = const Size(412, 1600),
  double text = 1,
}) async {
  useFake<CatalogRepository>(phones ?? FakePhones());
  useFake<SellRepository>(sell ?? FakeSell());
  useFake<AccountRepository>(requests ?? FakeRequests(sellRequest()));
  resolve<StoreHeader>().value = header;
  addTearDown(() => resolve<StoreHeader>().value = null);
  ListingPicture.picture = (_) => MemoryImage(marketPhoto);
  addTearDown(ListingPicture.reset);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final cart = CartState();
  items.forEach(cart.add);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: cart),
        ChangeNotifierProvider(
          create: (_) => AuthState(FakeAuth())..user = {...user},
        ),
      ],
      child: MaterialApp(
        theme: buildAppTheme(),
        home: opened ? const Scaffold(body: Text('First page')) : page,
      ),
    ),
  );
  if (opened) {
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(MaterialPageRoute<void>(builder: (_) => page)),
    );
  }
  await settleSell(tester);
  return cart;
}
