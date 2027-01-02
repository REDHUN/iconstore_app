import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/api.dart';
import 'package:icon_customer/screens/chat_list/chat_list_screen.dart';
import 'package:icon_customer/screens/login/login_screen.dart';
import 'package:icon_customer/screens/market/widgets/market_filter_bar.dart';
import 'package:icon_customer/screens/my_listings/widgets/my_listing_row.dart';
import 'package:icon_customer/screens/shell/widgets/service_bar.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/app_glyph.dart';
import 'package:icon_customer/ui/components/app_pressable.dart';

import '../../support/components.dart';
import '../../support/login.dart' show loginButton, settleLogin;
import '../../support/market.dart';
import '../../support/seller.dart';

/// Words that stay together have a space between them that does not break.
Finder words(String text) => find.byWidgetPredicate((w) {
  if (w is! Text) return false;
  final said = w.data ?? w.textSpan?.toPlainText(includePlaceholders: false);
  return said?.replaceAll('\u00A0', ' ') == text;
});

Finder inAd(int id, Finder what) =>
    find.descendant(of: find.byKey(ValueKey(id)), matching: what);

void main() {
  setUpAll(loadAppFonts);

  group('the top', () {
    testWidgets('a new seller', (tester) async {
      await pumpSeller(tester, newSeller());

      expect(find.text('Seller hub'), findsOneWidget);
      expect(find.text('Customer 3210'), findsOneWidget);
      expect(find.text('C'), findsOneWidget);
      expect(words('Phone verified · New seller'), findsOneWidget);
      expect(loginButton('Back'), findsOneWidget);
      // One at the top, one in the row; neither has a number.
      expect(loginButton('Chats'), findsNWidgets(2));
      expect(find.text('0'), findsNothing);
    });

    testWidgets('a seller with ads, and chats to answer', (tester) async {
      await pumpSeller(tester, threeAds());

      expect(words('Phone verified · 2 active'), findsOneWidget);
      expect(loginButton('Chats, 2 to answer'), findsNWidgets(2));
      expect(
        find.descendant(
          of: loginButton('Chats, 2 to answer'),
          matching: find.text('2'),
        ),
        findsNWidgets(2),
      );
    });

    testWidgets('without a verified phone there is no tick', (tester) async {
      await pumpSeller(tester, threeAds(), user: const {'name': 'Asha'});

      expect(words('2 active'), findsOneWidget);
      expect(find.textContaining('Phone verified'), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) => w is AppIcon && w.glyph == AppGlyph.check,
        ),
        findsNothing,
      );
    });

    testWidgets('a number that was only typed in is not a verified one', (
      tester,
    ) async {
      await pumpSeller(
        tester,
        threeAds(),
        user: const {'phone': '9876543210', 'phone_verified': false},
      );
      expect(find.textContaining('Phone verified'), findsNothing);
    });

    testWidgets('a seller without a name', (tester) async {
      await pumpSeller(tester, newSeller(), user: const {'phone': '98'});
      expect(find.text('Marketplace seller'), findsOneWidget);
    });

    testWidgets('it does not say "New seller" before the server has', (
      tester,
    ) async {
      final shop = newSeller()
        ..fails = ApiException('The shop is closed.', status: 503);
      await pumpSeller(tester, shop);
      expect(words('Phone verified'), findsOneWidget);
      expect(find.text('The shop is closed.'), findsOneWidget);

      shop.fails = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(words('Phone verified · New seller'), findsOneWidget);
      expect(find.text('What are you selling?'), findsOneWidget);
    });

    testWidgets('Back closes the page', (tester) async {
      await pumpSeller(tester, newSeller());
      await tester.tap(loginButton('Back'));
      await tester.pumpAndSettle();
      expect(find.text('First page'), findsOneWidget);
    });

    testWidgets('the round button opens the chats', (tester) async {
      await pumpSeller(tester, newSeller());
      await tester.tap(loginButton('Chats').first);
      await settleLogin(tester);
      expect(find.byType(ChatListScreen), findsOneWidget);
    });
  });

  testWidgets('a new seller sees what to do, and where the ads will be', (
    tester,
  ) async {
    final screen = tester.ensureSemantics();
    await pumpSeller(tester, newSeller());

    expect(
      tester.getSemantics(loginButton('Your phone model, e.g. iPhone 13')),
      matchesSemantics(
        label: 'Your phone model, e.g. iPhone 13',
        isButton: true,
        hasTapAction: true,
        hasEnabledState: true,
        isEnabled: true,
      ),
    );
    expect(words('Photos: Front, Back, Bill'), findsOneWidget);
    expect(loginButton('Continue'), findsOneWidget);
    expect(find.text('Want cash today instead?'), findsOneWidget);
    expect(find.text('Your ads will live here'), findsOneWidget);
    expect(find.text('Views'), findsNothing);
    expect(find.byType(MarketChip), findsNothing);
    screen.dispose();
  });

  testWidgets('Saved ads has no number, how the ads do has', (tester) async {
    await pumpSeller(tester, threeAds());

    expect(loginButton('Saved ads'), findsOneWidget);
    // Once: under "Saved" in the card of the numbers.
    expect(find.text('57'), findsOneWidget);
    expect(
      find.descendant(of: loginButton('Saved ads'), matching: find.text('57')),
      findsNothing,
    );
    for (final said in ['214', 'Views', '9', 'Leads', 'Saved']) {
      expect(find.text(said), findsOneWidget, reason: said);
    }
    for (final gone in ['Chats to\nanswer', 'Active\nlistings']) {
      expect(find.text(gone), findsNothing);
    }
  });

  testWidgets('a server that says nothing about the seller', (tester) async {
    await pumpSeller(tester, threeAds()..summary = const {});
    expect(words('Phone verified · 2 active'), findsOneWidget);
    expect(find.text('Views'), findsNothing);
    expect(find.byType(MyListingRow), findsNWidgets(3));
  });

  group('the filters', () {
    testWidgets('have their numbers and show their ads', (tester) async {
      await pumpSeller(tester, threeAds());

      for (final (label, ads) in [
        ('All (3)', [1, 2, 3]),
        ('Active (2)', [1, 2]),
        ('Sold (1)', [3]),
        ('Needs renewal (1)', [2]),
      ]) {
        await tester.ensureVisible(loginButton(label));
        await tester.tap(loginButton(label));
        await tester.pumpAndSettle();
        final shown = tester
            .widgetList<MyListingRow>(find.byType(MyListingRow))
            .map((row) => row.listing['id']);
        expect(shown, ads, reason: label);
        expect(
          tester
              .widgetList<MarketChip>(find.byType(MarketChip))
              .where((chip) => chip.chosen)
              .map((chip) => chip.label),
          [label],
        );
        // One of them is always on, so there is no cross to take it off.
        expect(
          find.byWidgetPredicate(
            (w) => w is AppIcon && w.glyph == AppGlyph.close,
          ),
          findsNothing,
        );
      }
    });

    testWidgets('say when there is nothing behind them', (tester) async {
      final shop = threeAds()..mine = [myAd(1, 'active', 'Active')];
      await pumpSeller(tester, shop);

      await tester.tap(loginButton('Sold (0)'));
      await tester.pumpAndSettle();
      expect(find.text('No listings in this category.'), findsOneWidget);
      await tester.ensureVisible(loginButton('Needs renewal (0)'));
      await tester.tap(loginButton('Needs renewal (0)'));
      await tester.pumpAndSettle();
      expect(find.text('No listings need renewal right now.'), findsOneWidget);
    });
  });

  group('an ad', () {
    testWidgets('has the buttons that belong to its state', (tester) async {
      final shop = threeAds()
        ..mine = [
          ...threeAds().mine,
          myAd(4, 'hidden', 'Hidden by admin', more: {'needs_renewal': true}),
        ];
      await pumpSeller(tester, shop);

      for (final (id, buttons) in [
        (1, ['Mark sold']),
        (2, ['Renew', 'Mark sold']),
        (3, ['Relist']),
        (4, <String>[]),
      ]) {
        final found = tester
            .widgetList<AppPressable>(inAd(id, find.byType(AppPressable)))
            .map((button) => button.semanticLabel);
        expect(found, buttons, reason: 'ad $id');
      }
      expect(inAd(1, words('Active · 22 h ago')), findsOneWidget);
      expect(inAd(3, words('Sold · 6 days ago')), findsOneWidget);
      expect(inAd(4, words('Hidden by admin · 22 h ago')), findsOneWidget);
    });

    testWidgets('its dot is green, grey or red', (tester) async {
      final shop = threeAds()
        ..mine = [
          myAd(1, 'active', 'Active'),
          myAd(2, 'sold', 'Sold'),
          myAd(3, 'expired', 'Expired'),
        ];
      await pumpSeller(tester, shop);
      final colors = tester.element(find.byType(MyListingRow).first).colors;
      for (final (id, color) in [
        (1, colors.success),
        (2, colors.textDisabled),
        (3, colors.danger),
      ]) {
        expect(
          inAd(
            id,
            find.byWidgetPredicate(
              (w) =>
                  w is Container &&
                  w.decoration is BoxDecoration &&
                  (w.decoration! as BoxDecoration).shape == BoxShape.circle &&
                  (w.decoration! as BoxDecoration).color == color,
            ),
          ),
          findsOneWidget,
          reason: 'ad $id',
        );
      }
    });

    testWidgets('its buttons wait for the server', (tester) async {
      final shop = threeAds()..wait = Completer<void>();
      await pumpSeller(tester, shop);

      await tester.tap(inAd(2, loginButton('Renew')));
      await tester.pump();
      expect(inAd(2, find.byType(CircularProgressIndicator)), findsOneWidget);
      // Neither again, nor something else, nor the ad behind the button.
      await tester.tap(inAd(2, loginButton('Renew, please wait')));
      await tester.tap(inAd(2, loginButton('Mark sold')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(shop.changes, ['renew 2']);
      expect(find.text('Seller hub'), findsOneWidget);

      shop.wait!.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Listing renewed and bumped to top.'), findsOneWidget);
      expect(inAd(2, loginButton('Renew')), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('says it is sold, also when it leaves the list with that', (
      tester,
    ) async {
      final shop = threeAds();
      await pumpSeller(tester, shop);
      await tester.tap(loginButton('Active (2)'));
      await tester.pumpAndSettle();

      shop.mine = [myAd(1, 'sold', 'Sold'), ...shop.mine.skip(1)];
      await tester.tap(inAd(1, loginButton('Mark sold')));
      await tester.pumpAndSettle();
      expect(shop.changes, ['sold 1']);
      expect(find.byKey(const ValueKey(1)), findsNothing);
      expect(find.text('Marked as sold.'), findsOneWidget);
    });

    testWidgets('is put on sale again, and a refusal is told', (tester) async {
      final shop = threeAds();
      await pumpSeller(tester, shop);
      await tester.tap(inAd(3, loginButton('Relist')));
      await tester.pumpAndSettle();
      expect(shop.changes, ['active 3']);
      expect(find.text('Listing is active again.'), findsOneWidget);

      shop.fails = 'Not today.';
      await tester.tap(inAd(3, loginButton('Relist')));
      await tester.pumpAndSettle();
      expect(find.text('Not today.'), findsOneWidget);
      expect(inAd(3, loginButton('Relist')), findsOneWidget);
    });

    testWidgets('is one thing to a screen reader, and then its buttons', (
      tester,
    ) async {
      final screen = tester.ensureSemantics();
      await pumpSeller(tester, threeAds());
      expect(
        find.bySemanticsLabel(RegExp(r'^Phone 2, ₹20,002, Active · 5.days')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Renew'), findsOneWidget);
      expect(find.bySemanticsLabel('Mark sold'), findsNWidgets(2));
      screen.dispose();
    });
  });

  group('not logged in', () {
    testWidgets('asks for the login', (tester) async {
      await pumpSeller(tester, threeAds(), loggedIn: false);
      expect(find.text('Seller hub'), findsOneWidget);
      expect(find.text('Log in to post an ad'), findsOneWidget);
      expect(find.text('Customer 3210'), findsNothing);
      expect(find.text('What are you selling?'), findsNothing);

      await tester.tap(loginButton('Log in'));
      await settleLogin(tester);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('and shows the page once somebody is', (tester) async {
      final auth = await pumpSeller(tester, threeAds(), loggedIn: false);
      await auth.verifyOtp('9876543210', '1234');
      await tester.pumpAndSettle();
      expect(find.byType(MyListingRow), findsNWidgets(3));
    });
  });

  group('inside the Marketplace', () {
    testWidgets('it has neither Back nor a sky of its own', (tester) async {
      await pumpSeller(tester, threeAds(), embedded: true);
      expect(loginButton('Back'), findsNothing);
      expect(find.byType(HeaderSky), findsNothing);
      expect(find.text('Seller hub'), findsOneWidget);
      expect(find.text('Customer 3210'), findsOneWidget);
      expect(loginButton('Chats, 2 to answer'), findsNWidgets(2));
      expect(find.byType(MyListingRow), findsNWidgets(3));
    });

    testWidgets('and asks for the login too', (tester) async {
      await pumpSeller(tester, threeAds(), embedded: true, loggedIn: false);
      expect(loginButton('Back'), findsNothing);
      expect(find.text('Log in to post an ad'), findsOneWidget);
    });
  });

  group('everything fits', () {
    const name = 'Venkatanarasimharajuvaripeta Subramaniam Krishnamoorthy';
    for (final (size, text) in [
      (const Size(360, 640), 1.0),
      (const Size(320, 640), 1.3),
      (const Size(360, 640), 2.0),
      (const Size(915, 412), 1.0),
      (const Size(915, 412), 2.0),
    ]) {
      for (final embedded in [false, true]) {
        testWidgets('$size, text $text${embedded ? ', embedded' : ''}', (
          tester,
        ) async {
          final shop = threeAds()
            ..mine = [
              ...threeAds().mine,
              myAd(
                4,
                'hidden',
                'Hidden by admin',
                more: {
                  'title': 'Samsung Galaxy S24 Ultra 5G, 12 GB / 512 GB',
                  'price': 1137900,
                  'is_inspected': true,
                },
              ),
            ];
          await pumpSeller(
            tester,
            shop,
            size: size,
            text: text,
            embedded: embedded,
            user: const {'name': name, 'phone': '98'},
          );
          expect(find.text(name), findsOneWidget);
          await tester.dragUntilVisible(
            find.byKey(const ValueKey(4)),
            find.byType(ListView),
            const Offset(0, -200),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
        testWidgets('$size, text $text, logged out, $embedded', (tester) async {
          await pumpSeller(
            tester,
            FakeMarket(const []),
            size: size,
            text: text,
            embedded: embedded,
            loggedIn: false,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
