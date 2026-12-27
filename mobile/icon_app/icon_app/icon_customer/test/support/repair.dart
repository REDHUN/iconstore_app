import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/brand_logo.dart';
import 'package:icon_customer/common/widgets/listing_picture.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/repositories/repair_repository.dart';
import 'package:icon_customer/theme/theme.dart';

import 'market.dart' show marketPhoto;

const apple = {'id': 1, 'name': 'Apple', 'logo': null};

Map<String, dynamic> phone(int id, String name, [Object? series]) => {
  'id': id,
  'name': name,
  'display_name': 'Apple $name',
  'series': series,
  'image': null,
};

Map<String, dynamic> service(int id, String name, {int months = 0}) => {
  'id': id,
  'name': name,
  'image': null,
  'description': 'About $name',
  'warranty_months': months,
};

Map<String, dynamic> priceOf(
  int id,
  Map<String, dynamic> service,
  num price, [
  Map<String, dynamic> more = const {},
]) => {
  'id': id,
  'issue': service,
  'price': price,
  'warranty_months': service['warranty_months'],
  ...more,
};

/// The shop's answers, and what it was asked.
class FakeRepair implements RepairRepository {
  List<Map<String, dynamic>> issues;
  List<Map<String, dynamic>> prices;
  List<Map<String, dynamic>> models;
  List<String> series;
  bool issuesFail = false;

  /// While this is set the phones do not arrive.
  Completer<void>? wait;
  final asked = <({String? series, String query})>[];

  FakeRepair({
    this.issues = const [],
    this.prices = const [],
    this.models = const [],
    this.series = const [],
  });

  @override
  Future<List<dynamic>> fetchIssues() async =>
      issuesFail ? throw Exception('no services') : issues;

  @override
  Future<List<dynamic>> fetchBrands() async => const [apple];

  @override
  Future<List<String>> fetchSeries({int? brandId}) async => series;

  @override
  Future<List<dynamic>> fetchModels({
    int? brandId,
    String? series,
    String query = '',
    int? limit,
  }) async {
    asked.add((series: series, query: query));
    final found = [
      for (final model in models)
        if ((series == null || model['series'] == series) &&
            '${model['name']}'.toLowerCase().contains(query.toLowerCase()))
          model,
    ];
    await wait?.future;
    return found;
  }

  @override
  Future<Map<String, dynamic>> fetchModelDetail(int modelId) async => {
    ...phone(modelId, 'iPhone 17e'),
    'repair_prices': prices,
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// [page] with [shop] behind it, once its answers are here.
Future<void> pumpRepair(
  WidgetTester tester,
  FakeRepair shop,
  Widget page, {
  Size size = const Size(412, 915),
  double text = 1,
}) async {
  setupDependencies();
  if (sl.isRegistered<RepairRepository>()) sl.unregister<RepairRepository>();
  sl.registerSingleton<RepairRepository>(shop);
  ListingPicture.picture = (_) => MemoryImage(marketPhoto);
  addTearDown(ListingPicture.reset);
  addTearDown(BrandLogo.reset);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: page));
  await tester.pumpAndSettle();
}
