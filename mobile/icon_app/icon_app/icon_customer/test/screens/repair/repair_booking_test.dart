import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/common.dart';
import 'package:icon_customer/repositories/repair_repository.dart';
import 'package:icon_customer/screens/repair_booking/repair_booking_screen.dart';

import '../../support/components.dart';
import '../../support/sell.dart';
import '../../support/seller.dart' show useFake;

class _Shop implements RepairRepository {
  final sent = <Map<String, dynamic>>[];

  @override
  Future<Map<String, dynamic>> createBooking(Map<String, dynamic> body) async {
    sent.add(body);
    return {'id': 1, 'name': 'REP/1'};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The booking of a repair asks for a day and a slot as selling a phone does, and
/// had the same slots that were over.
void main() {
  setUpAll(loadAppFonts);

  testWidgets('a slot that has begun cannot be booked', (tester) async {
    var now = DateTime(2026, 12, 27, 13, 30);
    final shop = _Shop();
    useFake<RepairRepository>(shop);
    await pumpSell(
      tester,
      RepairBookingScreen(
        model: const {'id': 3, 'display_name': 'Apple iPhone 15'},
        prices: const [
          {
            'id': 5,
            'price': 1200,
            'issue': {'id': 1, 'name': 'Battery'},
          },
        ],
        clock: () => now,
      ),
      user: const {'street': 'A', 'street2': '', 'city': 'B', 'zip': '688525'},
      opened: true,
    );
    bool chosen(String words) =>
        tester.widget<Pill>(find.widgetWithText(Pill, words)).selected;

    expect(chosen('12 PM - 3 PM'), isTrue);
    await tester.tap(find.text('Today'));
    await settleSell(tester);
    expect(chosen('3 PM - 6 PM'), isTrue);
    await tester.tap(find.text('9 AM - 12 PM'), warnIfMissed: false);
    await settleSell(tester);
    expect(chosen('3 PM - 6 PM'), isTrue);

    now = DateTime(2026, 12, 27, 15);
    final confirm = find.byType(FilledButton);
    await tester.tap(confirm);
    await settleSell(tester);
    expect(find.text('Choose a time slot'), findsOneWidget);
    expect(shop.sent, isEmpty);

    await tester.tap(find.text('6 PM - 9 PM'));
    await settleSell(tester);
    await tester.pump(const Duration(seconds: 6));
    await tester.tap(confirm);
    await settleSell(tester);
    expect(shop.sent.single['booking_slot'], '18_21');
    expect(shop.sent.single['booking_date'], '2026-12-27');
  });
}
