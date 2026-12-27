import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/screens/sell_booking/sell_booking_screen.dart';
import 'package:icon_customer/screens/sell_request_detail/sell_request_detail_screen.dart';

import '../../support/components.dart';
import '../../support/sell.dart';

const _home = {
  'street': 'Kalasiveli',
  'street2': 'Panthezham Road',
  'city': 'Muhamma',
  'zip': '688525',
};

void main() {
  setUpAll(loadAppFonts);

  late DateTime now;
  late FakeSell sell;
  setUp(() {
    now = DateTime(2026, 12, 27, 8);
    sell = FakeSell();
  });

  Future<void> open(
    WidgetTester tester, {
    Map<String, dynamic> user = _home,
    FakePhones? phones,
    Size size = const Size(412, 1600),
    double text = 1,
  }) => pumpSell(
    tester,
    SellBookingScreen(
      variant: const {'id': 31, 'name': '128 GB'},
      quote: const {'price': 15390},
      optionIds: const [10, 22],
      clock: () => now,
    ),
    phones: phones,
    sell: sell,
    user: user,
    opened: true,
    size: size,
    text: text,
  );

  Finder confirm() => find.bySemanticsLabel('Confirm & sell for \u20b915,390');
  Finder slot(String words) => find.bySemanticsLabel(words);
  Finder today() => find.bySemanticsLabel('Today, 27 Dec');

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.tap(what);
    await settleSell(tester);
  }

  /// Whether a screen reader says it can be chosen, and that it is.
  (bool, bool) said(WidgetTester tester, Finder what) {
    final flags = tester.getSemantics(what).getSemanticsData().flagsCollection;
    return (
      flags.isEnabled.toBoolOrNull() ?? false,
      flags.isSelected.toBoolOrNull() ?? false,
    );
  }

  testWidgets('a pickup is sent as it was filled in', (tester) async {
    await open(tester);
    await tap(tester, find.bySemanticsLabel('Tue, 29 Dec'));
    await tap(tester, slot('3 PM - 6 PM'));
    await tester.enterText(find.byType(TextField).last, ' name@okbank ');
    await tap(tester, confirm());
    expect(sell.sent.single, {
      'variant_id': 31,
      'option_ids': [10, 22],
      'service_mode': 'pickup',
      ..._home,
      'pickup_date': '2026-12-29',
      'pickup_slot': '15_18',
      'store_id': null,
      'payout_method': 'upi',
      'upi_id': 'name@okbank',
    });
    expect(find.byType(SellRequestDetail), findsOneWidget);
    expect(find.text('Pickup booked!'), findsOneWidget);
  });

  testWidgets('says what is missing in the address, and sends nothing', (
    tester,
  ) async {
    await open(tester, user: const {'zip': '12'});
    await tap(tester, confirm());
    expect(find.text('Required'), findsNWidgets(2));
    expect(find.text('Valid PIN'), findsOneWidget);
    expect(sell.sent, isEmpty);
  });

  testWidgets('the UPI ID is asked only for UPI', (tester) async {
    await open(tester);
    expect(find.byType(TextField), findsNWidgets(5));
    await tap(tester, find.bySemanticsLabel('Cash'));
    expect(find.byType(TextField), findsNWidgets(4));
    await tap(tester, confirm());
    expect(sell.sent.single['payout_method'], 'cash');
  });

  testWidgets('while it is sent the button waits', (tester) async {
    sell.hold = Completer();
    await open(tester);
    await tap(tester, confirm());
    expect(find.text('Booking...'), findsOneWidget);
    await tester.tap(find.text('Booking...'), warnIfMissed: false);
    await settleSell(tester);
    expect(sell.sent, hasLength(1));
    sell.hold!.complete();
    await settleSell(tester);
    expect(find.byType(SellRequestDetail), findsOneWidget);
  });

  group('slots that are over', () {
    testWidgets('today at half past one: the first that is left is taken', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      now = DateTime(2026, 12, 27, 13, 30);
      await open(tester);
      // Tomorrow is chosen, and all of it is still to come.
      expect(said(tester, slot('9 AM - 12 PM')), (true, true));
      await tap(tester, today());
      expect(said(tester, slot('9 AM - 12 PM')), (false, false));
      expect(said(tester, slot('12 PM - 3 PM')), (false, false));
      expect(said(tester, slot('3 PM - 6 PM')), (true, true));
      // One that has begun cannot be pressed.
      await tester.tap(slot('12 PM - 3 PM'), warnIfMissed: false);
      await settleSell(tester);
      expect(said(tester, slot('3 PM - 6 PM')), (true, true));
      await tap(tester, confirm());
      expect(sell.sent.single['pickup_date'], '2026-12-27');
      expect(sell.sent.single['pickup_slot'], '15_18');
      handle.dispose();
    });

    testWidgets('in the evening there is no today', (tester) async {
      final handle = tester.ensureSemantics();
      now = DateTime(2026, 12, 27, 19, 30);
      await open(tester);
      expect(said(tester, today()), (false, false));
      await tester.tap(today(), warnIfMissed: false);
      await settleSell(tester);
      final tomorrow = find.bySemanticsLabel('Mon, 28 Dec');
      expect(said(tester, tomorrow), (true, true));
      handle.dispose();
    });

    testWidgets('one that begins while the page is open is not sent', (
      tester,
    ) async {
      now = DateTime(2026, 12, 27, 8, 50);
      await open(tester);
      await tap(tester, today());
      now = DateTime(2026, 12, 27, 9, 1);
      await tap(tester, confirm());
      expect(find.text('Choose a time slot'), findsOneWidget);
      expect(sell.sent, isEmpty);
      await tap(tester, slot('12 PM - 3 PM'));
      await tap(tester, confirm());
      expect(sell.sent.single['pickup_slot'], '12_15');
      await tester.pump(const Duration(seconds: 6));
    });
  });

  group('drop at store', () {
    testWidgets('a store has to be chosen, and its hours are shown when there '
        'are any', (tester) async {
      await open(tester);
      await tap(tester, find.bySemanticsLabel('Drop at store'));
      expect(find.text('Address'), findsNothing);
      expect(find.text('10 AM - 8 PM'), findsOneWidget);
      expect(find.textContaining('false'), findsNothing);
      await tap(tester, confirm());
      expect(find.text('Choose a store'), findsOneWidget);
      expect(sell.sent, isEmpty);
      await tester.pump(const Duration(seconds: 6));
      await tap(tester, find.text('iCON Kochi'));
      await tap(tester, confirm());
      expect(sell.sent.single['service_mode'], 'store');
      expect(sell.sent.single['store_id'], 2);
    });

    testWidgets('needs no slot, also late in the evening', (tester) async {
      await open(tester);
      await tap(tester, today());
      now = DateTime(2026, 12, 27, 22);
      await tap(tester, find.bySemanticsLabel('Drop at store'));
      await tap(tester, find.text('iCON Kochi'));
      await tap(tester, confirm());
      expect(sell.sent, hasLength(1));
    });

    testWidgets('a shop without stores says so', (tester) async {
      await open(tester, phones: FakePhones()..stores = []);
      await tap(tester, find.bySemanticsLabel('Drop at store'));
      expect(find.text('No stores available'), findsOneWidget);
    });
  });

  testWidgets('nothing is cut on small, large and turned phones', (
    tester,
  ) async {
    for (final (size, text) in [
      (const Size(320, 640), 1.0),
      (const Size(360, 640), 2.0),
      (const Size(480, 1040), 1.3),
      (const Size(915, 412), 1.0),
    ]) {
      await open(tester, size: size, text: text, user: const {});
      await tap(tester, confirm());
      expectNoOverflow(tester);
      final drop = find.bySemanticsLabel('Drop at store');
      await tester.ensureVisible(drop);
      await tester.pump();
      await tap(tester, drop);
      expectNoOverflow(tester);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
