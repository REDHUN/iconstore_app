import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/booking_slots.dart';

void main() {
  const today = '2026-12-27';
  DateTime at(int hour, [int minute = 0]) =>
      DateTime(2026, 12, 27, hour, minute);
  List<String> left(DateTime now) => [
    for (final (slot, _) in kSlots)
      if (slotIsOpen(today, slot, now)) slot,
  ];

  test('a slot of today can be chosen until it begins', () {
    expect(left(at(8, 59)), ['09_12', '12_15', '15_18', '18_21']);
    expect(left(at(9)), ['12_15', '15_18', '18_21']);
    expect(left(at(17, 59)), ['18_21']);
    expect(left(at(19, 30)), isEmpty);
  });

  test('today is over with its last slot, and other days are not', () {
    expect(dayIsOpen(today, at(17, 59)), isTrue);
    expect(dayIsOpen(today, at(18)), isFalse);
    expect(dayIsOpen('2026-12-28', at(23, 59)), isTrue);
    expect(dayIsOpen('2026-12-26', at(8)), isFalse);
  });

  test('a slot that has begun gives way to the first one that is left', () {
    expect(slotOn(today, '09_12', at(13, 30)), '15_18');
    expect(slotOn(today, '18_21', at(13, 30)), '18_21');
    expect(slotOn(today, '09_12', at(19, 30)), isNull);
    expect(slotOn('2026-12-28', '09_12', at(19, 30)), '09_12');
    expect(slotOn(today, null, at(8)), isNull);
  });

  test('nothing is sent without a slot that is still to come', () {
    expect(slotProblem(today, '12_15', at(11, 59)), isNull);
    expect(slotProblem(today, '12_15', at(12)), 'Choose a time slot');
    expect(slotProblem(today, null, at(8)), 'Choose a time slot');
    expect(slotProblem(null, '12_15', at(8)), 'Choose a time slot');
  });

  test('seven days, over the end of a year', () {
    final days = bookingDays(at(19, 30));
    expect(days, hasLength(7));
    expect(days.first, DateTime(2026, 12, 27));
    expect(days.last, DateTime(2027, 1, 2));
    expect(tomorrow(DateTime(2026, 12, 31, 23)), '2027-01-01');
  });
}
