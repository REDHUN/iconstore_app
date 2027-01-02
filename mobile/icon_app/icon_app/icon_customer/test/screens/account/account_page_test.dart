import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/api.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/repositories/account_repository.dart';
import 'package:icon_customer/repositories/market_repository.dart';
import 'package:icon_customer/repositories/shop_repository.dart';
import 'package:icon_customer/screens/account/account_screen.dart';
import 'package:icon_customer/screens/login/login_screen.dart';
import 'package:icon_customer/screens/my_listings/my_listings_screen.dart';
import 'package:icon_customer/screens/notifications/notifications_screen.dart';
import 'package:icon_customer/screens/orders/orders_screen.dart';
import 'package:icon_customer/screens/profile/profile_screen.dart';
import 'package:icon_customer/screens/repairs/repairs_screen.dart';
import 'package:icon_customer/screens/saved_listings/saved_listings_screen.dart';
import 'package:icon_customer/screens/sell_requests/sell_requests_screen.dart';
import 'package:icon_customer/screens/stores/stores_screen.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/state/market_state.dart';
import 'package:icon_customer/state/store_header.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/app_pressable.dart';
import 'package:provider/provider.dart';

import '../../support/components.dart';
import '../../support/login.dart'
    show FakeLogin, loginButton, settleLogin, watchBrowser;
import '../../support/seller.dart' show newSeller, useFake;

class _FakeAccount implements AccountRepository {
  @override
  String serverBaseUrl = 'http://shop.test';

  @override
  Future<void> updateServerBaseUrl(String url) async => serverBaseUrl = url;
  @override
  Future<Map<String, dynamic>> fetchNotifications() async => const {
    'items': <dynamic>[],
  };
  @override
  Future<List<dynamic>> fetchStores() async => const [];
  @override
  Future<List<dynamic>> fetchOrders() async => const [];
  @override
  Future<List<dynamic>> fetchRepairs() async => const [];
  @override
  Future<List<dynamic>> fetchSellRequests() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeShop implements ShopRepository {
  int style = 0;

  @override
  Future<int> getNavStyle() async => style;
  @override
  Future<void> setNavStyle(int style) async => this.style = style;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _customer = {'name': 'Customer 3210', 'phone': '9876543210'};

/// The Account page as a tab, or with [pushed] over a first page.
Future<
  ({AuthState auth, _FakeAccount account, _FakeShop shop, FakeLogin server})
>
pumpAccount(
  WidgetTester tester, {
  Map<String, dynamic>? user = _customer,
  bool pushed = false,
  bool? showServer,
  Size size = const Size(412, 1600),
  EdgeInsets inset = EdgeInsets.zero,
  double text = 1,
  AppColors? theme,
}) async {
  final account = _FakeAccount();
  final shop = _FakeShop();
  final market = newSeller();
  useFake<AccountRepository>(account);
  useFake<ShopRepository>(shop);
  useFake<MarketRepository>(market);
  resolve<StoreHeader>().value = null;
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = tester.view.viewPadding = FakeViewPadding(
    left: inset.left,
    top: inset.top,
    bottom: inset.bottom,
  );
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  final server = FakeLogin();
  if (user != null) await server.saveToken('a');
  final auth = AuthState(server);
  if (user != null) auth.user = Map.of(user);

  // Without a word about the row, it is what the build says.
  final page = showServer == null
      ? const AccountScreen()
      : AccountScreen(showServer: showServer);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider(create: (_) => MarketState(market)),
      ],
      child: MaterialApp(
        theme: theme == null ? buildAppTheme() : buildAppTheme(theme),
        home: pushed ? const Scaffold(body: Text('First page')) : page,
      ),
    ),
  );
  if (pushed) {
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute<void>(builder: (_) => page));
  }
  await settleLogin(tester);
  return (auth: auth, account: account, shop: shop, server: server);
}

/// What each tile and row opens.
const _behindLogin = {
  'My orders': OrdersScreen,
  'My marketplace ads': MyListingsScreen,
  'Saved ads': SavedListingsScreen,
  'Sell requests': SellRequestsScreen,
  'Repairs': RepairsScreen,
  'Notifications': NotificationsScreen,
};

void main() {
  setUpAll(loadAppFonts);

  group('the first card', () {
    testWidgets('says who is logged in', (tester) async {
      await pumpAccount(tester);

      expect(find.text('Account'), findsOneWidget);
      expect(find.text('Customer 3210'), findsOneWidget);
      expect(find.text('C'), findsOneWidget);
      expect(find.text('+91 98765 43210'), findsOneWidget);
      expect(find.text('Welcome to iCON'), findsNothing);

      await tester.tap(loginButton('Edit profile'));
      await settleLogin(tester);
      expect(find.byType(ProfileScreen), findsOneWidget);
    });

    testWidgets('somebody without a name', (tester) async {
      await pumpAccount(tester, user: const {'phone': '9876543210'});
      expect(find.text('iCON customer'), findsOneWidget);
    });

    testWidgets('asks for the login', (tester) async {
      await pumpAccount(tester, user: null);

      expect(find.text('Welcome to iCON'), findsOneWidget);
      expect(
        find.text('Log in to track orders, pickups and repairs.'),
        findsOneWidget,
      );
      expect(loginButton('Edit profile'), findsNothing);

      await tester.tap(loginButton('Log in or sign up'));
      await settleLogin(tester);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    Finder boy() => find.byWidgetPredicate(
      (w) =>
          w is Image &&
          w.image is ResizeImage &&
          (w.image as ResizeImage).imageProvider ==
              const AssetImage(AppAccount.boy),
    );

    testWidgets('has the boy where there is room for him', (tester) async {
      await pumpAccount(tester, user: null);
      expect(boy(), findsOneWidget);
    });

    testWidgets('is a smaller boy on a narrow phone', (tester) async {
      await pumpAccount(tester, user: null, size: const Size(360, 1600));
      final small = tester.getSize(boy());
      expect(small.height, lessThan(AppAccount.boySize.height));
    });

    testWidgets('goes without him at 200%', (tester) async {
      await pumpAccount(
        tester,
        user: null,
        size: const Size(360, 2400),
        text: 2,
      );
      expect(boy(), findsNothing);
      expect(find.text('Welcome to iCON'), findsOneWidget);
    });
  });

  group('what the tiles and rows open', () {
    for (final MapEntry(key: name, value: page) in _behindLogin.entries) {
      testWidgets('$name, logged in', (tester) async {
        await pumpAccount(tester);
        await tester.tap(loginButton(name));
        await settleLogin(tester);
        expect(find.byType(page), findsOneWidget);
        expect(find.byType(LoginScreen), findsNothing);
      });

      testWidgets('$name asks for the login first', (tester) async {
        await pumpAccount(tester, user: null);
        await tester.tap(loginButton(name));
        await settleLogin(tester);
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.byType(page), findsNothing);
      });
    }

    testWidgets('the stores are for everybody', (tester) async {
      await pumpAccount(tester, user: null);
      await tester.tap(loginButton('Find an iCON store'));
      await settleLogin(tester);
      expect(find.byType(StoresScreen), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
    });
  });

  group('the navigation', () {
    testWidgets('is chosen in a sheet, and kept', (tester) async {
      final it = await pumpAccount(tester);
      expect(find.text('One bar'), findsOneWidget);

      await tester.tap(loginButton('Navigation, One bar'));
      await settleLogin(tester);
      expect(
        find.text(
          'Store, Market, Repair, Sell and Account on one bar that is always '
          'there.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Classic'));
      await settleLogin(tester);

      expect(it.shop.style, 1);
      expect(loginButton('Navigation, Classic'), findsOneWidget);
    });

    testWidgets('stays when the sheet is closed', (tester) async {
      final it = await pumpAccount(tester);
      await tester.tap(loginButton('Navigation, One bar'));
      await settleLogin(tester);
      await tester.tapAt(const Offset(200, 20));
      await settleLogin(tester);
      expect(it.shop.style, 0);
      expect(find.text('One bar'), findsOneWidget);
    });
  });

  group('the server', () {
    testWidgets('has no row for a customer', (tester) async {
      await pumpAccount(tester, showServer: false);
      expect(find.text('Server'), findsNothing);
      expect(find.text('http://shop.test'), findsNothing);
      expect(find.text('Navigation'), findsOneWidget);
    });

    testWidgets('has the last row in an app to try out', (tester) async {
      final it = await pumpAccount(tester, showServer: true);
      expect(
        tester.getTopLeft(find.text('Server')).dy,
        greaterThan(tester.getTopLeft(find.text('Navigation')).dy),
      );

      await tester.tap(loginButton('Server, http://shop.test'));
      await settleLogin(tester);
      await tester.enterText(find.byType(TextField), 'http://other.test');
      await tester.tap(find.text('Save'));
      await settleLogin(tester);
      expect(it.account.serverBaseUrl, 'http://other.test');
      expect(find.text('http://other.test'), findsOneWidget);
      await tester.pump(const Duration(seconds: 8));
    });

    // The tests run in debug mode, where the row is there. An app for customers
    // is built without it, so there this is false.
    testWidgets('is shown as the build says', (tester) async {
      await pumpAccount(tester);
      expect(AccountScreen.builtForTesting, isTrue);
      expect(find.text('Server'), findsOneWidget);
    });
  });

  group('Back', () {
    testWidgets('is not there on the tab', (tester) async {
      await pumpAccount(tester);
      expect(loginButton('Back'), findsNothing);
    });

    testWidgets('goes to the page it was opened from', (tester) async {
      await pumpAccount(tester, pushed: true);
      await tester.tap(loginButton('Back'));
      await settleLogin(tester);
      expect(find.byType(AccountScreen), findsNothing);
      expect(find.text('First page'), findsOneWidget);
    });

    testWidgets('does not come when a page opens over the tab', (tester) async {
      await pumpAccount(tester);
      await tester.tap(loginButton('Find an iCON store'));
      await settleLogin(tester);
      expect(
        find.descendant(
          of: find.byType(AccountScreen, skipOffstage: false),
          matching: find.byWidgetPredicate(
            (w) => w is AppPressable && w.semanticLabel == 'Back',
            skipOffstage: false,
          ),
        ),
        findsNothing,
      );
    });
  });

  group('Log out', () {
    testWidgets('logs out, and the page asks for the login', (tester) async {
      final it = await pumpAccount(tester);
      await tester.tap(loginButton('Log out'));
      await settleLogin(tester);
      expect(it.auth.user, isNull);
      expect(find.text('Welcome to iCON'), findsOneWidget);
      expect(loginButton('Log out'), findsNothing);
    });

    testWidgets('is not there when nobody is logged in', (tester) async {
      await pumpAccount(tester, user: null);
      expect(find.text('Log out'), findsNothing);
      expect(
        find.text('iCON · Sell · Buy refurbished · Repair'),
        findsOneWidget,
      );
    });
  });

  group('the terms and the privacy policy', () {
    for (final (name, address) in const [
      ('Terms of use', 'http://shop.test/terms-of-use'),
      ('Privacy policy', 'http://shop.test/privacy-policy'),
    ]) {
      testWidgets('$name is for everybody', (tester) async {
        final opened = watchBrowser(tester);
        await pumpAccount(tester, user: null);
        await tester.tap(loginButton(name));
        await settleLogin(tester);
        expect(opened, [address]);
        expect(find.byType(LoginScreen), findsNothing);
      });
    }

    testWidgets('say so when they cannot be opened', (tester) async {
      watchBrowser(tester, works: false);
      await pumpAccount(tester);
      await tester.tap(loginButton('Terms of use'));
      await settleLogin(tester);
      expect(
        find.text('Could not open the page. Please try again.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 8));
    });
  });

  group('Delete my account', () {
    Future<void> ask(WidgetTester tester) async {
      await tester.tap(loginButton('Delete my account'));
      await settleLogin(tester);
      expect(find.text('Delete your account?'), findsOneWidget);
    }

    testWidgets('is not there when nobody is logged in', (tester) async {
      await pumpAccount(tester, user: null);
      expect(find.text('Delete my account'), findsNothing);
    });

    testWidgets('does nothing after Cancel', (tester) async {
      final it = await pumpAccount(tester);
      await ask(tester);
      await tester.tap(find.text('Cancel'));
      await settleLogin(tester);
      expect(it.server.asked, isEmpty);
      expect(it.auth.loggedIn, isTrue);
      expect(find.text('Customer 3210'), findsOneWidget);
    });

    testWidgets('deletes it, and the page asks for the login', (tester) async {
      final it = await pumpAccount(tester);
      await ask(tester);
      await tester.tap(find.text('Delete'));
      await settleLogin(tester);
      expect(it.server.asked, ['delete']);
      expect(it.auth.loggedIn, isFalse);
      expect(it.auth.user, isNull);
      expect(find.text('Your account is deleted.'), findsOneWidget);
      expect(find.text('Welcome to iCON'), findsOneWidget);
      expect(find.text('Delete my account'), findsNothing);
      await tester.pump(const Duration(seconds: 8));
    });

    testWidgets('waits for the server, once', (tester) async {
      final it = await pumpAccount(tester);
      final wait = it.server.wait = Completer<void>();
      await ask(tester);
      await tester.tap(find.text('Delete'));
      await tester.pump();
      await tester.tap(find.text('Deleting…'));
      await tester.tap(find.text('Cancel'));
      await tester.tapAt(const Offset(5, 5));
      await settleLogin(tester);
      expect(it.server.asked, ['delete']);
      expect(find.text('Deleting…'), findsOneWidget);
      wait.complete();
      await settleLogin(tester);
      expect(it.auth.loggedIn, isFalse);
      await tester.pump(const Duration(seconds: 8));
    });

    testWidgets('says what has to be finished first', (tester) async {
      final it = await pumpAccount(tester);
      it.server.error = ApiException('This is not finished yet: S00042.');
      await ask(tester);
      await tester.tap(find.text('Delete'));
      await settleLogin(tester);
      expect(find.text('This is not finished yet: S00042.'), findsOneWidget);
      expect(it.auth.loggedIn, isTrue);
      await tester.tap(find.text('Cancel'));
      await settleLogin(tester);
      expect(find.text('Customer 3210'), findsOneWidget);
    });

    testWidgets('fits a narrow phone at 200%', (tester) async {
      final it = await pumpAccount(tester, size: const Size(320, 640), text: 2);
      it.server.error = ApiException('This is not finished yet: S00042.');
      await tester.drag(find.byType(ListView), const Offset(0, -4000));
      await settleLogin(tester);
      await ask(tester);
      await tester.tap(find.text('Delete'));
      await settleLogin(tester);
      expect(tester.takeException(), isNull);
    });
  });

  group('everything fits', () {
    const long = {
      'name': 'Venkatanarasimharajuvaripeta Subramaniam Krishnamoorthy',
      'phone': '9876543210',
    };
    for (final (name, size, text) in const [
      ('a low phone', Size(360, 640), 1.0),
      ('a narrow phone', Size(320, 640), 1.0),
      ('a large phone', Size(480, 1040), 1.0),
      ('on its side', Size(915, 412), 1.0),
      ('text at 130%', Size(360, 640), 1.3),
      ('text at 200%', Size(360, 640), 2.0),
      ('text at 200%, narrow', Size(320, 640), 2.0),
    ]) {
      for (final user in [null, _customer, long]) {
        final who = user == null
            ? 'nobody'
            : '${user['name']}'.split(' ').first;
        testWidgets('$name, $who', (tester) async {
          await pumpAccount(
            tester,
            user: user,
            size: size,
            text: text,
            pushed: user == long,
            inset: const EdgeInsets.only(top: 40, bottom: 20),
          );
          expect(tester.takeException(), isNull);
          await tester.drag(find.byType(ListView), const Offset(0, -4000));
          await settleLogin(tester);
          expect(tester.takeException(), isNull);
          expect(
            find.text('iCON · Sell · Buy refurbished · Repair').hitTestable(),
            findsOneWidget,
          );
        });
      }
    }

    // The words of a tile do not run into its picture.
    for (final width in const [320.0, 340.0, 360.0, 412.0, 480.0]) {
      testWidgets('the tag is clear of the name at $width', (tester) async {
        await pumpAccount(tester, size: Size(width, 1600));
        final lines =
            tester.getSize(find.text('My marketplace ads')).height / 21;
        final tag = tester.getRect(
          find.descendant(
            of: loginButton('My marketplace ads'),
            matching: find.byType(Image),
          ),
        );
        final name = tester.getRect(find.text('My marketplace ads'));
        // Beside the picture there are two lines at most. With more, it is
        // under them.
        if (width >= 360) expect(lines, lessThanOrEqualTo(2));
        if (lines > 2) expect(tag.top, greaterThanOrEqualTo(name.bottom));
      });
    }
  });

  testWidgets('the colours follow the theme of the shop', (tester) async {
    await pumpAccount(
      tester,
      theme: AppThemeColors.of(
        main: const Color(0xFFFFF3B0),
        accent: const Color(0xFFE8540F),
        page: const Color(0xFFFFFDF5),
        text: const Color(0xFF1A1A1A),
      ),
    );
    final disc = tester.widget<Text>(find.text('C'));
    // Dark on the pale yellow, where it is white on the navy of today.
    expect(disc.style!.color!.computeLuminance(), lessThan(0.1));
  });
}
