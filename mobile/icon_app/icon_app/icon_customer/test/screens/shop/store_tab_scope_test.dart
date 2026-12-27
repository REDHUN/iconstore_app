import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/repositories/shop_repository.dart';
import 'package:icon_customer/screens/product_list/product_list_view_model.dart';
import 'package:icon_customer/screens/shop/models/home_layout_model.dart';
import 'package:icon_customer/screens/shop/shop_view_model.dart';

import '../../support/home_layouts.dart';

/// Which phones a list opened from the Store shows: those of the tab in sight.

class _Server implements ShopRepository {
  /// Holds the answer back, as a slow connection does.
  Completer<void>? wait;

  @override
  Future<HomeLayoutResponse?> getCachedDynamicHome() async => null;

  @override
  Future<HomeLayoutResponse> fetchDynamicHome({
    String? platform,
    String? appVersion,
    String layoutKey = 'store_home',
  }) async {
    await wait?.future;
    return HomeLayoutResponse.fromJson({
      'layout_key': layoutKey,
      'layout_version': 1,
      'cache_ttl': 300,
      'phone_types': kLayoutPhoneTypes[layoutKey],
      'sections': [bannerSection()],
    }, fetchedAtUtc: DateTime.now().toUtc());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName}');
}

void main() {
  late _Server server;
  late ShopViewModel store;

  setUp(() {
    setupDependencies();
    server = _Server();
    store = ShopViewModel(repository: server);
    addTearDown(store.dispose);
  });

  List<String> listed() {
    final list = ProductListViewModel(repository: server);
    addTearDown(list.dispose);
    return list.phoneTypes;
  }

  test('going back to a tab shows the phones of that tab again', () async {
    await store.load(forceRefresh: true);
    expect(listed(), ['new']);
    // Twice round: the second time both pages are already on the phone.
    for (var i = 0; i < 2; i++) {
      await store.selectConditionTab(1);
      expect(listed(), ['refurbished']);
      await store.selectConditionTab(0);
      expect(listed(), ['new']);
    }
  });

  test(
    'a list opened before the new tab has arrived is already its own',
    () async {
      await store.load(forceRefresh: true);
      server.wait = Completer();
      final arriving = store.selectConditionTab(1);
      expect(listed(), ['refurbished']);
      server.wait!.complete();
      await arriving;
      expect(listed(), ['refurbished']);
    },
  );
}
