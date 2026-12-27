import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/design/icon_states.dart';
import 'package:icon_customer/core/api.dart';
import 'package:icon_customer/screens/sell_request_detail/sell_request_detail_screen.dart';
import 'package:icon_customer/screens/sell_request_detail/widgets/sell_request_steps.dart';

import '../../support/components.dart';
import '../../support/sell.dart';

const _dropOff = {
  'service_mode': 'store',
  'store': {'id': 2, 'name': 'iCON Kochi', 'address': 'MG Road, Kochi, 682016'},
};

void main() {
  setUpAll(loadAppFonts);

  Future<FakeRequests> open(
    WidgetTester tester, {
    Map<String, dynamic> more = const {},
    bool justBooked = false,
    Object? error,
    Size size = const Size(412, 1600),
    double text = 1,
  }) async {
    final requests = FakeRequests(sellRequest(more))..error = error;
    await pumpSell(
      tester,
      SellRequestDetail(id: 1, justBooked: justBooked),
      requests: requests,
      opened: true,
      size: size,
      text: text,
    );
    return requests;
  }

  List<String> steps(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(of: find.byType(SellSteps), matching: find.byType(Text)),
    ))
      text.data!,
  ];

  testWidgets('a pickup, right after it was booked', (tester) async {
    await open(tester, justBooked: true);
    expect(find.text('Pickup booked!'), findsOneWidget);
    expect(find.text('Our agent will call before arriving.'), findsOneWidget);
    expect(steps(tester), [
      'Pickup requested',
      'Pickup scheduled',
      'Device inspected',
      'Device collected',
      'Payment sent',
    ]);
    expect(find.text('SELL/2026/00001'), findsOneWidget);
    expect(find.text('Pickup'), findsOneWidget);
    expect(find.text('Address'), findsOneWidget);
    expect(find.text('UPI'), findsOneWidget);
    // What the server has nothing for is left out.
    for (final none in ['Store', 'Payment ref', 'Final price']) {
      expect(find.text(none), findsNothing, reason: none);
    }
    expect(find.textContaining('false'), findsNothing);
  });

  testWidgets('a phone that is brought has the words of a store', (
    tester,
  ) async {
    await open(tester, more: _dropOff, justBooked: true);
    expect(find.text('Drop-off booked!'), findsOneWidget);
    expect(find.text('Bring your phone to iCON Kochi.'), findsOneWidget);
    expect(steps(tester), [
      'Request received',
      'Store visit confirmed',
      'Device inspected',
      'Device handed over',
      'Payment sent',
    ]);
    expect(find.text('Store'), findsOneWidget);
    expect(find.text('iCON Kochi\nMG Road, Kochi, 682016'), findsOneWidget);
    expect(find.textContaining('ickup'), findsNothing);
    expect(find.textContaining('agent'), findsNothing);
    expect(find.textContaining('09:00'), findsNothing);
  });

  testWidgets('a screen reader says how far it is', (tester) async {
    await open(tester, more: {'state': 'inspected'});
    for (final words in [
      'Pickup requested, done',
      'Pickup scheduled, done',
      'Device inspected, reached',
      'Device collected, still to come',
      'Payment sent, still to come',
    ]) {
      expect(find.bySemanticsLabel(words), findsOneWidget);
    }
    expect(
      tester.widget<Text>(find.text('Device inspected')).style!.fontWeight,
      FontWeight.w600,
    );
  });

  testWidgets('a paid request has its final price and the payment', (
    tester,
  ) async {
    await open(
      tester,
      more: {
        'state': 'paid',
        'final_price': 14500,
        'upi_id': 'name@okbank',
        'payout_reference': 'UTR 4512',
        'can_cancel': false,
      },
    );
    expect(find.text('Pickup booked!'), findsNothing);
    expect(find.bySemanticsLabel('Payment sent, reached'), findsOneWidget);
    expect(find.text('\u20b915,390'), findsOneWidget);
    expect(find.text('Final price'), findsOneWidget);
    expect(find.text('\u20b914,500'), findsOneWidget);
    expect(find.text('UPI name@okbank'), findsOneWidget);
    expect(find.text('UTR 4512'), findsOneWidget);
    expect(find.text('Cancel request'), findsNothing);
  });

  testWidgets('cancelling asks first, and then there are no steps', (
    tester,
  ) async {
    final requests = await open(tester, justBooked: true);
    await tester.tap(find.bySemanticsLabel('Cancel request'));
    await settleSell(tester);
    expect(find.text('Cancel this sell request?'), findsOneWidget);
    await tester.tap(find.text('No'));
    await settleSell(tester);
    expect(requests.cancelled, 0);

    await tester.tap(find.bySemanticsLabel('Cancel request'));
    await settleSell(tester);
    await tester.tap(find.text('Yes, cancel'));
    await settleSell(tester);
    expect(requests.cancelled, 1);
    expect(find.byType(SellSteps), findsNothing);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('Pickup booked!'), findsNothing);
    expect(find.text('Cancel request'), findsNothing);
  });

  testWidgets('a failure can be tried again', (tester) async {
    final requests = await open(
      tester,
      error: ApiException('No connection.', code: 'network'),
    );
    requests.error = null;
    tester.widget<IconErrorState>(find.byType(IconErrorState)).onRetry!();
    await settleSell(tester);
    expect(find.byType(SellSteps), findsOneWidget);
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
      await open(
        tester,
        more: {
          ..._dropOff,
          'device':
              'Samsung Galaxy Z Fold6 Ultra Special Edition (12 GB / 512 GB)',
          'final_price': 118000,
          'payout_reference': 'UTR 4512 9981 0032 7741 0098',
        },
        justBooked: true,
        size: size,
        text: text,
      );
      expectNoOverflow(tester);
      await tester.drag(find.byType(ListView), const Offset(0, -900));
      await settleSell(tester);
      expectNoOverflow(tester);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
