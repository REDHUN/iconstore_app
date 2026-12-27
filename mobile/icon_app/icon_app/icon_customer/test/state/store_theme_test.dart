import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/repositories/shop_repository.dart';
import 'package:icon_customer/state/store_theme.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/mock_network.dart';

const _onam = {
  'main_color': '#7A1F2B',
  'accent_color': '#B45309',
  'page_color': '#FFFBF2',
  'text_color': '#2A1215',
};
const _maroon = Color(0xFF7A1F2B);
const _key = 'app_theme_v1';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  /// What the shop answers; [none] is no internet.
  const none = Object();
  Future<void> withShop(
    WidgetTester tester,
    Object? Function() theme,
    Future<void> Function(StoreTheme) body,
  ) => runWithClient(
    () async {
      final chosen = StoreTheme(resolve<ShopRepository>());
      await tester.pumpWidget(
        AppThemeScope(
          chosen: chosen,
          builder: (_, theme) => MaterialApp(
            theme: theme,
            home: Builder(
              builder: (context) => ColoredBox(
                key: const Key('main'),
                color: context.colors.actionPrimary,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await body(chosen);
      await tester.pumpWidget(const SizedBox());
      chosen.dispose();
    },
    () => MockAdapter((request) async {
      expect(request.path, endsWith('/app/theme'));
      final answer = theme();
      if (identical(answer, none)) throw DioException(requestOptions: request);
      return ResponseBody.fromString(
        jsonEncode({'ok': true, 'data': answer}),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }),
  );

  Color main(WidgetTester tester) =>
      tester.widget<ColoredBox>(find.byKey(const Key('main'))).color;

  Future<String?> kept() async =>
      (await SharedPreferences.getInstance()).getString(_key);

  final own = AppThemeColors.own.actionPrimary;

  testWidgets('the app wears the theme, keeps it, and takes it off again', (
    tester,
  ) async {
    Object? answer = {'theme': _onam};
    await withShop(tester, () => answer, (_) async {
      expect(main(tester), _maroon);
      expect(jsonDecode((await kept())!), _onam);

      answer = {'theme': null};
      await tester.pump(StoreTheme.every);
      await tester.pumpAndSettle();
      expect(main(tester), own);
      expect(await kept(), isNull);
    });
  });

  testWidgets('with no internet it wears the one it wore last', (tester) async {
    SharedPreferences.setMockInitialValues({_key: jsonEncode(_onam)});
    await withShop(tester, () => none, (_) async {
      expect(main(tester), _maroon);
      expect(await kept(), isNotNull);
    });
  });

  testWidgets('without a theme, and with an older shop, it is as it was', (
    tester,
  ) async {
    for (final answer in [
      {'theme': null},
      <String, Object>{},
      {'theme': 'red'},
      {'theme': <String, Object>{}},
      none,
    ]) {
      await withShop(tester, () => answer, (chosen) async {
        expect(main(tester), own, reason: '$answer');
        expect(chosen.value, anyOf(isNull, same(AppThemeColors.own)));
      });
    }
  });

  testWidgets('something else kept on the phone is no theme', (tester) async {
    SharedPreferences.setMockInitialValues({_key: '{broken'});
    await withShop(tester, () => none, (_) async => expect(main(tester), own));
  });

  testWidgets('one colour that cannot be read loses only that colour', (
    tester,
  ) async {
    final c = StoreTheme.colorsOf({..._onam, 'accent_color': '#80B45309'})!;
    expect(c.actionPrimary, _maroon);
    expect(c.accent, AppThemeColors.own.accent);
  });

  testWidgets('it asks every five minutes, on coming back, and not away', (
    tester,
  ) async {
    final shop = _CountingShop();
    final chosen = StoreTheme(shop);
    void to(List<AppLifecycleState> states) =>
        states.forEach(tester.binding.handleAppLifecycleStateChanged);
    void listener() {}

    chosen.addListener(listener);
    await tester.pump();
    expect(shop.asked, 1);
    await tester.pump(StoreTheme.every);
    expect(shop.asked, 2);
    to([
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);
    await tester.pump(StoreTheme.every * 3);
    expect(shop.asked, 2);
    to([
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await tester.pump();
    expect(shop.asked, 3);
    await tester.pump(StoreTheme.every);
    expect(shop.asked, 4);
    chosen.removeListener(listener);
    await tester.pump(StoreTheme.every * 3);
    expect(shop.asked, 4, reason: 'nobody is listening');
    chosen.dispose();
  });
}

class _CountingShop implements ShopRepository {
  var asked = 0;

  @override
  Future<Map<String, dynamic>> fetchAppTheme() async {
    asked++;
    return {'theme': null};
  }

  @override
  Future<Map<String, dynamic>?> keptAppTheme() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
