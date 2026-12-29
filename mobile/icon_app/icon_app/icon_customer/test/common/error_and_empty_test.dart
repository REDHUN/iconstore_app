import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/animations/animated_empty_state.dart';
import 'package:icon_customer/common/widgets/common.dart';
import 'package:icon_customer/common/widgets/design/icon_states.dart';
import 'package:icon_customer/core/api.dart';
import 'package:icon_customer/repositories/market_repository.dart';
import 'package:icon_customer/repositories/shop_repository.dart';
import 'package:icon_customer/screens/chat_list/chat_list_screen.dart';
import 'package:icon_customer/screens/market/widgets/market_blocks.dart';
import 'package:icon_customer/screens/market/widgets/market_filter_bar.dart';
import 'package:icon_customer/screens/market/widgets/market_top.dart';
import 'package:icon_customer/screens/product_list/product_list_screen.dart';
import 'package:icon_customer/screens/product_list/widgets/phones_top.dart';
import 'package:icon_customer/screens/shell/widgets/light_empty.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/state/cart_state.dart';
import 'package:icon_customer/state/market_state.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/app_buttons.dart';
import 'package:provider/provider.dart';

import '../support/components.dart';
import '../support/login.dart' show FakeLogin;
import '../support/market.dart';
import '../support/mock_network.dart';
import '../support/seller.dart' show useFake;

final _network = ApiException('Cannot reach the iCON server.', code: 'network');

const _offlineWords =
    'Check your internet connection and try again. Nothing was lost.';
const _wrongWords = 'Our end had a problem. Give it another try in a moment.';

Future<void> _pump(
  WidgetTester tester,
  Widget state, {
  Size size = const Size(412, 700),
  double text = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(body: state),
    ),
  );
  await tester.pump();
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// How large the light is on the screen: as wide as the picture's box. Nothing
/// where it is not there.
double _light(WidgetTester tester) => tester
    .getSize(
      find.ancestor(
        of: find.byType(RoundLight),
        matching: find.byType(FittedBox),
      ),
    )
    .width;

/// A Marketplace that can be slow.
class _SlowMarket extends FakeMarket {
  _SlowMarket(super.ads);

  Completer<void>? answer;

  @override
  Future<Map<String, dynamic>> fetchListings(Map<String, dynamic> query) async {
    await answer?.future;
    return super.fetchListings(query);
  }
}

class _Chats extends FakeMarket {
  _Chats() : super(const []);

  int times = 0;
  Completer<void>? answer;

  @override
  Future<Map<String, dynamic>> fetchThreads() async {
    times++;
    await answer?.future;
    if (fails != null) throw fails!;
    return {'items': const []};
  }
}

Future<void> _openChats(WidgetTester tester, _Chats shop) async {
  useFake<MarketRepository>(shop);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(412, 915);
  addTearDown(tester.view.reset);
  final server = FakeLogin();
  await server.saveToken('a');
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthState(server)),
        ChangeNotifierProvider(create: (_) => MarketState(shop)),
      ],
      child: MaterialApp(theme: buildAppTheme(), home: const ChatListScreen()),
    ),
  );
  await _settle(tester);
}

/// A shop whose list of phones fails while [error] is set.
class _Phones implements ShopRepository {
  Object? error;
  Completer<void>? wait;

  _Phones(this.error);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName != #fetchProducts) {
      return super.noSuchMethod(invocation);
    }
    return _answer();
  }

  Future<Map<String, dynamic>> _answer() async {
    await wait?.future;
    if (error case final error?) throw error;
    return {'items': const [], 'brands': const [], 'has_more': false};
  }
}

void main() {
  setUpAll(loadAppFonts);

  test('each kind has a picture that exists', () async {
    for (final kind in EmptyStateKind.values) {
      final file = await rootBundle.load(kind.picture.asset);
      expect(file.lengthInBytes, greaterThan(1000), reason: '$kind');
    }
  });

  test('only a server that was not reached is no connection', () {
    expect(ApiException.isOffline(_network), isTrue);
    expect(ApiException.isOffline(ApiException('No.')), isFalse);
    expect(ApiException.isOffline(ApiException('No.', status: 500)), isFalse);
    expect(ApiException.isOffline(Exception('network')), isFalse);
    expect(ApiException.isOffline(null), isFalse);
  });

  group('one message for one problem:', () {
    final widgets = <String, Widget Function(ApiException error)>{
      'ErrorView': (error) => ErrorView(error, onRetry: () {}),
      'IconErrorState': (error) => IconErrorState(error: error, onRetry: () {}),
      'AnimatedErrorView': (error) => AnimatedErrorView(
        offline: ApiException.isOffline(error),
        onRetry: () {},
      ),
      'AnimatedEmptyState': (error) => AnimatedEmptyState(
        kind: ApiException.isOffline(error)
            ? EmptyStateKind.noInternet
            : EmptyStateKind.serverError,
        onAction: () {},
      ),
    };
    for (final MapEntry(key: name, value: build) in widgets.entries) {
      testWidgets(name, (tester) async {
        await _pump(tester, build(_network));
        expect(find.text('No connection'), findsOneWidget);
        expect(find.text(_offlineWords), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);

        await _pump(tester, build(ApiException(_wrongWords, status: 500)));
        expect(find.text('Something went wrong'), findsOneWidget);
        expect(find.text(_wrongWords), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);
      });
    }

    testWidgets('an error without a status is not "No connection"', (
      tester,
    ) async {
      for (final view in [
        ErrorView(ApiException('This phone is gone.'), onRetry: () {}),
        IconErrorState(error: ApiException('This phone is gone.')),
      ]) {
        await _pump(tester, view);
        expect(find.text('No connection'), findsNothing);
        expect(find.text('Something went wrong'), findsOneWidget);
        expect(find.text('This phone is gone.'), findsOneWidget);
      }
    });

    testWidgets('a fault of the app is not shown to a customer', (
      tester,
    ) async {
      await _pump(
        tester,
        ErrorView(StateError('type Null is not a Map'), onRetry: () {}),
      );
      expect(find.textContaining('Null'), findsNothing);
      expect(find.text(_wrongWords), findsOneWidget);
    });

    testWidgets('the inline notice says "Try again" too', (tester) async {
      await _pump(tester, IconInlineError(message: 'No.', onRetry: () {}));
      expect(find.text('Try again'), findsOneWidget);
    });
  });

  group('what the server says', () {
    Future<Object> ask(int status, String body) => runWithClient(
      () async {
        try {
          return await Api.instance.get('/any') as Object;
        } on ApiException catch (error) {
          return error;
        }
      },
      () => MockAdapter(
        (_) async => ResponseBody.fromString(
          body,
          status,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        ),
      ),
    );

    for (final (what, body, words) in [
      (
        'in its own words is the sentence',
        jsonEncode({
          'ok': false,
          'error': {'code': 'closed', 'message': 'The shop is closed today.'},
        }),
        'The shop is closed today.',
      ),
      (
        'with nothing in it is our sentence',
        '<html>Bad gateway</html>',
        _wrongWords,
      ),
      ('without a message is our sentence', '{"ok": false}', _wrongWords),
    ]) {
      testWidgets(what, (tester) async {
        final error = (await tester.runAsync(() => ask(502, body)))!;
        await _pump(tester, ErrorView(error, onRetry: () {}));
        expect(find.text('Something went wrong'), findsOneWidget);
        expect(find.text(words), findsOneWidget);
        expect(find.textContaining('502'), findsNothing);
      });
    }

    testWidgets('no answer at all is no connection', (tester) async {
      final error = await tester.runAsync(
        () => runWithClient<Object?>(() async {
          try {
            return await Api.instance.get('/any');
          } on ApiException catch (error) {
            return error;
          }
        }, () => MockAdapter((_) => throw Exception('no route'))),
      );
      expect(ApiException.isOffline(error), isTrue);
    });
  });

  group('trying again', () {
    testWidgets('two quick taps are one request, and the button waits', (
      tester,
    ) async {
      var asked = 0;
      var answer = Completer<void>();
      await _pump(
        tester,
        ErrorView(
          _network,
          onRetry: () {
            asked++;
            return answer.future;
          },
        ),
      );
      await tester.tap(find.text('Try again'));
      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(asked, 1);
      expect(find.text('Trying...'), findsOneWidget);
      await tester.tap(find.text('Trying...'));
      expect(asked, 1);

      answer.complete();
      await tester.pump();
      await tester.pump();
      expect(find.text('Trying...'), findsNothing);
      answer = Completer<void>()..complete();
      await tester.tap(find.text('Try again'));
      expect(asked, 2);
      await tester.pump();
    });

    testWidgets('also where nothing is waited for', (tester) async {
      var asked = 0;
      await _pump(
        tester,
        IconErrorState(error: _network, onRetry: () => asked++),
      );
      await tester.tap(find.text('Try again'));
      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(asked, 1);
      await tester.pump();
      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(asked, 2);
    });

    testWidgets('the button of an empty page keeps its words', (tester) async {
      final answer = Completer<void>();
      await _pump(
        tester,
        AnimatedEmptyState(
          kind: EmptyStateKind.messages,
          actionLabel: 'Log in',
          onAction: () => answer.future,
        ),
      );
      await tester.tap(find.text('Log in'));
      await tester.pump();
      expect(find.text('Log in'), findsOneWidget);
      answer.complete();
      await tester.pump();
    });
  });

  group('the room', () {
    testWidgets('the boy stands on the foot of his light, a little taller', (
      tester,
    ) async {
      await _pump(tester, ErrorView(_network, onRetry: () {}));
      final light = tester.getRect(find.byType(RoundLight));
      final boy = tester.getRect(find.byType(Image));
      expect(light.width, AppStates.lightBoy);
      expect(boy.bottom, closeTo(light.bottom, 4));
      expect(boy.top, inInclusiveRange(light.top - 24, light.top));

      final title = tester.getRect(find.text('No connection'));
      expect(title.top - light.bottom, inInclusiveRange(24, 34));
      final button = tester.getRect(find.byType(PrimaryButton));
      expect(button.left, AppStates.side);
      expect(button.right, 412 - AppStates.side);
      expect(button.height, 56);
      // As much over it as under it.
      expect(light.bottom - 244 + button.bottom, closeTo(700, 12));
    });

    testWidgets('a thing is in the middle of its light', (tester) async {
      for (final (compact, size) in [(false, 216.0), (true, 150.0)]) {
        await _pump(
          tester,
          AnimatedEmptyState(kind: EmptyStateKind.search, compact: compact),
        );
        final light = tester.getRect(find.byType(RoundLight));
        expect(light.width, closeTo(size, 0.01));
        expect(
          (tester.getCenter(find.byType(Image)) - light.center).distance,
          lessThan(1),
        );
        expect(find.byType(PrimaryButton), findsNothing);
      }
    });

    testWidgets('with less of it the picture is smaller, and then gone', (
      tester,
    ) async {
      final sizes = <double>[];
      for (final height in [700.0, 420.0, 360.0, 300.0, 200.0]) {
        await _pump(
          tester,
          ErrorView(_network, onRetry: () {}),
          size: Size(360, height),
        );
        expect(tester.takeException(), isNull);
        sizes.add(_light(tester));
      }
      expect(sizes.first, AppStates.lightBoy);
      for (final size in sizes) {
        expect(size == 0 || size >= AppStates.lightLeast - 0.01, isTrue);
      }
      expect(sizes, orderedEquals([...sizes]..sort((a, b) => b.compareTo(a))));
      expect(sizes[1], inExclusiveRange(110, 230));
      expect(sizes.last, 0);
    });

    testWidgets('large words scroll, and none is cut', (tester) async {
      await _pump(
        tester,
        ErrorView(_network, onRetry: () {}),
        size: const Size(320, 260),
        text: 2,
      );
      expect(tester.takeException(), isNull);
      expect(_light(tester), 0);
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -900),
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(PrimaryButton)).bottom, lessThan(260));
    });

    testWidgets('it can fill what is left of a page that scrolls', (
      tester,
    ) async {
      await _pump(
        tester,
        CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: SizedBox(height: 200)),
            SliverFillRemaining(
              hasScrollBody: false,
              child: ErrorView(_network, onRetry: () {}),
            ),
          ],
        ),
        size: const Size(412, 640),
      );
      expect(tester.takeException(), isNull);
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(scroll.position.maxScrollExtent, 0);
      expect(_light(tester), greaterThan(110));
    });
  });

  testWidgets('a screen reader reads the words as one, and by itself', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, ErrorView(_network, onRetry: () {}));
    expect(
      tester.getSemantics(find.text('No connection')),
      isSemantics(
        label: 'No connection\n$_offlineWords',
        isLiveRegion: true,
        isHeader: true,
      ),
    );
    expect(find.bySemanticsLabel('Try again'), findsOneWidget);

    await _pump(
      tester,
      const AnimatedEmptyState(kind: EmptyStateKind.messages),
    );
    expect(
      tester.getSemantics(find.text('No messages')),
      isSemantics(isLiveRegion: false),
    );
    semantics.dispose();
  });

  group('the Marketplace without a connection', () {
    testWidgets('says so, and has nothing round it that does not work', (
      tester,
    ) async {
      final shop = _SlowMarket([ad(1), ad(2)])..fails = _network;
      final (:page, market: _) = await pumpMarket(tester, shop);
      expect(find.text('No connection'), findsOneWidget);
      expect(find.text('Something went wrong'), findsNothing);
      expect(find.byType(MarketFilterRow), findsNothing);
      expect(find.byType(MarketCountLine), findsNothing);
      expect(find.byType(MarketViewSwitch), findsNothing);
      expect(find.byType(MarketTitle), findsOneWidget);
      expect(find.byType(MarketSearch), findsWidgets);

      // Not back before the phones are.
      shop.answer = Completer<void>();
      final again = page.load(reset: true);
      await tester.pump();
      expect(find.text('No connection'), findsNothing);
      expect(find.byType(MarketFilterRow), findsNothing);
      shop.answer!.complete();
      await again;
      await tester.pump();
      expect(find.text('No connection'), findsOneWidget);

      shop.fails = null;
      await tester.tap(find.text('Try again'));
      await _settle(tester);
      expect(find.text('Phone 1'), findsOneWidget);
      expect(find.byType(MarketFilterRow), findsWidgets);
      expect(find.byType(MarketCountLine), findsOneWidget);
    });

    testWidgets('a filter on a list that was read hides nothing', (
      tester,
    ) async {
      final shop = FakeMarket([ad(1)])..more = true;
      final (:page, market: _) = await pumpMarket(tester, shop);
      shop.fails = _network;
      await page.load();
      await tester.pump();
      expect(find.text('Phone 1'), findsOneWidget);
      shop.fails = null;
      page.toggleBrand(1);
      await tester.pump();
      expect(page.failed, isFalse);
      expect(find.byType(MarketFilterRow), findsWidgets);
      await _settle(tester);
    });
  });

  testWidgets('the chats without a connection say so, and the button waits', (
    tester,
  ) async {
    final shop = _Chats()..fails = _network;
    await _openChats(tester, shop);
    expect(find.text('No connection'), findsOneWidget);
    expect(find.text('Something went wrong'), findsNothing);

    final asked = shop.times;
    shop.answer = Completer<void>();
    await tester.tap(find.text('Try again'));
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(shop.times, asked + 1);
    expect(find.text('No connection'), findsOneWidget);
    expect(find.text('Trying...'), findsOneWidget);

    shop.fails = null;
    shop.answer!.complete();
    await _settle(tester);
    expect(find.text('No chats yet'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the list of phones without a connection has no sorting', (
    tester,
  ) async {
    final shop = _Phones(_network);
    useFake<ShopRepository>(shop);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CartState(),
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const ProductListScreen(title: 'Apple'),
        ),
      ),
    );
    await _settle(tester);
    final sort = find.bySemanticsLabel(RegExp('^Sort by'));
    expect(find.text('No connection'), findsOneWidget);
    expect(sort, findsNothing);
    expect(find.text('Apple'), findsOneWidget);
    expect(find.byType(PhonesSearch), findsOneWidget);
    expect(find.byType(PhonesBag), findsOneWidget);
    expect(find.bySemanticsLabel('Filters'), findsOneWidget);
    expect(find.bySemanticsLabel('Back'), findsOneWidget);

    shop.error = null;
    await tester.tap(find.text('Try again'));
    await _settle(tester);
    expect(find.text('No connection'), findsNothing);
    expect(sort, findsOneWidget);
  });
}
