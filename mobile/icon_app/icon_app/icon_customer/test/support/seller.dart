import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/listing_picture.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/repositories/market_repository.dart';
import 'package:icon_customer/screens/my_listings/my_listings_screen.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/state/market_state.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:provider/provider.dart';

import 'login.dart' show FakeLogin, settleLogin;
import 'market.dart';

/// An ad of the customer's own, put up [age] ago.
Map<String, dynamic> myAd(
  int id,
  String state,
  String stateLabel, {
  Duration age = const Duration(hours: 22, minutes: 30),
  Map<String, dynamic> more = const {},
}) => ad(id, {
  'state': state,
  'state_label': stateLabel,
  'needs_renewal': false,
  'published_at': DateTime.now()
      .toUtc()
      .subtract(age)
      .toIso8601String()
      .split('.')
      .first
      .replaceFirst('T', ' '),
  ...more,
});

/// Two ads on sale, one of them old, and one that is sold.
FakeMarket threeAds() => FakeMarket(const [])
  ..mine = [
    myAd(1, 'active', 'Active'),
    myAd(
      2,
      'active',
      'Active',
      age: const Duration(days: 5, hours: 1),
      more: {'needs_renewal': true},
    ),
    myAd(3, 'sold', 'Sold', age: const Duration(days: 6, hours: 1)),
  ]
  ..summary = const {
    'active_listings': 2,
    'chats_to_answer': 2,
    'listings_to_renew': 1,
    'clicks_on_listings': 214,
    'contact_taps': 9,
    'saved_count': 57,
  };

/// Somebody who has not posted yet.
FakeMarket newSeller() =>
    FakeMarket(const [])
      ..summary = const {'active_listings': 0, 'chats_to_answer': 0};

/// Puts [fake] where the app finds a [T], for this test.
void useFake<T extends Object>(T fake) {
  setupDependencies();
  if (sl.isRegistered<T>()) sl.unregister<T>();
  sl.registerSingleton<T>(fake);
}

/// The Seller hub over a first page, or inside the Marketplace.
Future<AuthState> pumpSeller(
  WidgetTester tester,
  FakeMarket shop, {
  bool loggedIn = true,
  Map<String, dynamic> user = const {
    'name': 'Customer 3210',
    'phone': '9876543210',
  },
  bool embedded = false,
  Size size = const Size(412, 1600),
  double text = 1,
  AppColors? theme,
}) async {
  useFake<MarketRepository>(shop);
  ListingPicture.picture = (_) => MemoryImage(marketPhoto);
  addTearDown(ListingPicture.reset);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  final server = FakeLogin();
  if (loggedIn) await server.saveToken('a');
  final auth = AuthState(server);
  if (loggedIn) auth.user = Map.of(user);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider(create: (_) => MarketState(shop)),
      ],
      child: MaterialApp(
        theme: theme == null ? buildAppTheme() : buildAppTheme(theme),
        home: embedded
            ? const Scaffold(body: MyListingsScreen(embedded: true))
            : const Scaffold(body: Text('First page')),
      ),
    ),
  );
  if (!embedded) {
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          MaterialPageRoute<void>(builder: (_) => const MyListingsScreen()),
        );
  }
  // The pictures of an error and of a page without ads float for ever.
  await settleLogin(tester);
  return auth;
}
