/// ─────────────────────────────────────────────────────────────────────────────
/// The times at which somebody can come, and which of them are still to come.
///
/// Every one of these is asked with the time it is, and never looks at the clock
/// itself: what may be chosen on a page that has been open for an hour is not
/// what could be chosen when it was opened.
/// ─────────────────────────────────────────────────────────────────────────────
library;

import 'format.dart';

/// The name the server has for a slot, and its words.
const kSlots = [
  ('09_12', '9 AM - 12 PM'),
  ('12_15', '12 PM - 3 PM'),
  ('15_18', '3 PM - 6 PM'),
  ('18_21', '6 PM - 9 PM'),
];

/// The days that are offered, today first.
List<DateTime> bookingDays(DateTime now) => [
  for (var i = 0; i < 7; i++) DateTime(now.year, now.month, now.day + i),
];

/// Whether [slot] on [date] has not begun yet.
bool slotIsOpen(String date, String slot, DateTime now) {
  final day = DateTime.tryParse(date);
  final hour = int.tryParse(slot.split('_').first);
  if (day == null || hour == null) return false;
  return DateTime(day.year, day.month, day.day, hour).isAfter(now);
}

/// Whether there is a slot left on [date].
bool dayIsOpen(String date, DateTime now) =>
    kSlots.any((slot) => slotIsOpen(date, slot.$1, now));

/// [slot] on [date], or the first one that is left when it has begun. Null when
/// none was chosen, and when none is left.
String? slotOn(String? date, String? slot, DateTime now) {
  if (date == null || slot == null || slotIsOpen(date, slot, now)) return slot;
  for (final other in kSlots) {
    if (slotIsOpen(date, other.$1, now)) return other.$1;
  }
  return null;
}

/// What keeps a booking on [date] in [slot] from being sent, or null.
String? slotProblem(String? date, String? slot, DateTime now) =>
    date == null || slot == null || !slotIsOpen(date, slot, now)
    ? 'Choose a time slot'
    : null;

/// The day after [now], on which every slot is still to come.
String tomorrow(DateTime now) => isoDate(bookingDays(now)[1]);
