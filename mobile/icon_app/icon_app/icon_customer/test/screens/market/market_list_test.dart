import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/marketplace_widgets.dart';
import 'package:icon_customer/screens/market/widgets/market_blocks.dart';
import 'package:icon_customer/screens/market/widgets/market_filter_bar.dart';

import '../../support/components.dart';
import '../../support/market.dart';

/// The order of what is on the page, and the white bar over a scrolled one.
void main() {
  setUpAll(loadAppFonts);

  double topOf(WidgetTester tester, Finder finder) =>
      tester.getTopLeft(finder).dy;

  testWidgets('the sell card stands after the fourth phone', (tester) async {
    await pumpMarket(
      tester,
      FakeMarket([for (var i = 1; i <= 8; i++) ad(i)]),
      height: 3000,
    );
    final sell = topOf(tester, find.byType(MarketSellCard));
    expect(sell, greaterThan(topOf(tester, find.text('Phone 4'))));
    expect(sell, lessThan(topOf(tester, find.text('Phone 5'))));
    expect(
      topOf(tester, find.byType(MarketSafetyCard)),
      greaterThan(topOf(tester, find.text('Phone 8'))),
    );
  });

  testWidgets('and after the last one when there are fewer', (tester) async {
    await pumpMarket(tester, FakeMarket([ad(1), ad(2), ad(3)]), height: 3000);
    expect(
      topOf(tester, find.byType(MarketSellCard)),
      greaterThan(topOf(tester, find.text('Phone 3'))),
    );
  });

  testWidgets('with no phones there is neither', (tester) async {
    await pumpMarket(tester, FakeMarket([]));
    expect(find.byType(MarketSellCard), findsNothing);
    expect(find.byType(MarketSafetyCard), findsNothing);
    expect(find.byType(ListingCard), findsNothing);
  });

  testWidgets('a list that could not be read does not say there are none', (
    tester,
  ) async {
    await pumpMarket(tester, FakeMarket([])..fails = Exception('no internet'));
    expect(find.textContaining('No phones'), findsNothing);
    expect(find.textContaining('0 phones'), findsNothing);
    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('my own ads are not among the others', (tester) async {
    await pumpMarket(
      tester,
      FakeMarket([
        ad(1),
        ad(2, {'is_mine': true}),
      ]),
      height: 3000,
    );
    expect(find.text('Phone 1'), findsOneWidget);
    expect(find.text('Phone 2'), findsNothing);
    expect(find.textContaining('1 phone', findRichText: true), findsOneWidget);
  });

  testWidgets('the white bar comes after a while and goes later', (
    tester,
  ) async {
    final (:page, market: _) = await pumpMarket(
      tester,
      FakeMarket([for (var i = 1; i <= 20; i++) ad(i)]),
    );
    final bar = find.byType(AnimatedSlide);
    bool shown() => tester.widget<AnimatedSlide>(bar).offset == Offset.zero;
    Future<void> to(double at) async {
      page.scrollController.jumpTo(at);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    expect(shown(), isFalse);
    await to(230);
    expect(shown(), isFalse);
    await to(260);
    expect(shown(), isTrue);
    // Between the two numbers it stays as it is.
    await to(230);
    expect(shown(), isTrue);
    await to(190);
    expect(shown(), isFalse);
  });

  testWidgets('typing goes on while the bar comes', (tester) async {
    final (:page, market: _) = await pumpMarket(
      tester,
      FakeMarket([for (var i = 1; i <= 20; i++) ad(i)]),
    );
    expect(find.byType(MarketSearchInput), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'pixel');
    page.scrollController.jumpTo(600);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(MarketSearchInput), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.focusNode!.hasFocus, isTrue);
    expect(field.controller!.text, 'pixel');
  });
}
