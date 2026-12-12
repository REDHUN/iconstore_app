import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/design/icon_merchandising.dart';
import 'package:icon_customer/core/theme.dart';
import 'package:icon_customer/repositories/shop_repository.dart';
import 'package:icon_customer/screens/product_details/widgets/product_summary.dart';
import 'package:icon_customer/screens/product_list/product_list_view_model.dart';
import 'package:icon_customer/screens/shop/shop_view_model.dart';
import 'package:icon_customer/services/api_service.dart';
import 'package:icon_customer/services/preferences_service.dart';
import 'package:icon_customer/services/shop_service.dart';

class RecordingApi extends ApiService {
  final queries = <Map<String, dynamic>>[];

  @override
  Future<dynamic> get(String path, [Map<String, dynamic>? query]) async {
    queries.add(Map.of(query ?? {}));
    if (path == '/shop/home') {
      return {
        'new_phones': [
          {'id': 1, 'name': 'New Phone'},
        ],
        'used_phones': [
          {'id': 2, 'name': 'Used Phone'},
        ],
        'refurbished_phones': [
          {'id': 3, 'name': 'Refurb Phone'},
        ],
      };
    }
    return {'items': [], 'brands': [], 'has_more': false};
  }
}

void main() {
  test('phone type filter reaches API and clears with other filters', () async {
    final api = RecordingApi();
    final vm = ProductListViewModel(
      initialBrandId: 7,
      repository: ShopRepository(ShopService(api), PreferencesService()),
    );
    addTearDown(vm.dispose);
    for (final type in ['new', 'used', 'refurbished']) {
      vm.selectPhoneType(type);
      await Future<void>.delayed(Duration.zero);
      expect(api.queries.last['phone_type'], type);
      expect(api.queries.last['brand_id'], 7);
      expect(api.queries.last['page'], 1);
    }
    vm.clearFilters();
    await Future<void>.delayed(Duration.zero);
    expect(api.queries.last['phone_type'], isNull);
    expect(api.queries.last['brand_id'], isNull);
  });

  test('switching phone type clears conflicting typed category', () async {
    final api = RecordingApi();
    final vm = ProductListViewModel(
      categoryId: 5,
      categoryPhoneType: 'used',
      initialPhoneType: 'used',
      repository: ShopRepository(ShopService(api), PreferencesService()),
    );
    addTearDown(vm.dispose);
    vm.selectPhoneType('new');
    await Future<void>.delayed(Duration.zero);
    expect(api.queries.last['phone_type'], 'new');
    expect(api.queries.last['category_id'], isNull);
  });

  test('store home exposes new, second-hand, and refurbished sections', () async {
    final api = RecordingApi();
    final vm = ShopViewModel(
      repository: ShopRepository(ShopService(api), PreferencesService()),
    );
    addTearDown(vm.dispose);
    await vm.load();
    expect(vm.newPhones.map((p) => p['id']), [1]);
    expect(vm.usedPhones.map((p) => p['id']), [2]);
    expect(vm.refurbishedPhones.map((p) => p['id']), [3]);
  });

  for (final label in ['Brand New', 'iCON Renewed', 'Pre-Owned']) {
    testWidgets('product details display $label without certification claim', (
      tester,
    ) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ProductSummary(
            product: {'name': 'Test phone', 'phone_type_label': label},
            price: 1000,
            savingPct: 0,
            chosenNames: const [],
          ),
        ),
      ));
      expect(find.text(label), findsOneWidget);
      expect(find.text('iCON Certified'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('phone type chips show high-contrast labels when unselected', (
    tester,
  ) async {
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: Scaffold(
          body: Column(
            children: [
              IconPhoneTypeChipRow(
                selectedType: selected,
                onSelected: (v) => selected = v,
              ),
              ChoiceChip(
                label: const Text('Theme chip'),
                selected: false,
                onSelected: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('All phones'), findsOneWidget);
    expect(find.text('Brand New'), findsOneWidget);
    expect(find.text('iCON Renewed'), findsOneWidget);
    expect(find.text('Pre-Owned'), findsOneWidget);

    final newText = tester.widget<AnimatedDefaultTextStyle>(
      find
          .ancestor(
            of: find.text('Brand New'),
            matching: find.byType(AnimatedDefaultTextStyle),
          )
          .first,
    );
    expect(newText.style.color, IconPalette.textPrimary);
    expect(Theme.of(tester.element(find.text('Theme chip'))).chipTheme.labelStyle?.color, IconPalette.textPrimary);
    expect(Theme.of(tester.element(find.text('Theme chip'))).chipTheme.secondaryLabelStyle?.color, AppColors.white);
  });
}
