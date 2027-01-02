import 'package:intl/intl.dart';

final _inr = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);

String inr(num? value) => _inr.format(value ?? 0);

/// "25,200", as [inr] writes it, for a field that has the ₹ in front of it.
String amountText(num value) => inr(value).replaceAll(RegExp(r'[^0-9,]'), '');

/// The amount in a field: 25200 for "25,200", and 0 for an empty one.
int amountOf(String typed) =>
    int.tryParse(typed.replaceAll(RegExp(r'\D'), '')) ?? 0;

/// [name] without [brand] at the start: "iPhone 16e", where the brand stands beside
/// it already.
String withoutBrand(String name, Object? brand) {
  final start = '${brand ?? ''} ';
  return start.trim().isNotEmpty &&
          name.length > start.length &&
          name.toLowerCase().startsWith(start.toLowerCase())
      ? name.substring(start.length).trimLeft()
      : name;
}

String niceDate(String? isoDate) {
  if (isoDate == null || isoDate.isEmpty) return '-';
  final d = DateTime.tryParse(isoDate);
  return d == null ? isoDate : DateFormat('EEE, d MMM yyyy').format(d);
}

String isoDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

/// "Just now", "5 min ago", "3 h ago", "2 days ago", "4 Dec" — for server UTC datetimes.
String timeAgo(String? utc) {
  if (utc == null || utc.isEmpty) return '';
  final d = DateTime.tryParse('${utc.replaceFirst(' ', 'T')}Z');
  if (d == null) return '';
  final diff = DateTime.now().toUtc().difference(d);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} h ago';
  if (diff.inDays == 1) return 'Yesterday';
  if (diff.inDays < 7) return '${diff.inDays} days ago';
  return DateFormat('d MMM').format(d.toLocal());
}

/// "Dec 2026" from a server UTC datetime.
String monthYear(String? utc) {
  final d = utc == null
      ? null
      : DateTime.tryParse('${utc.replaceFirst(' ', 'T')}Z');
  return d == null ? '' : DateFormat('MMM yyyy').format(d.toLocal());
}

/// A product name with its condition stripped out, for display.
///
/// The catalogue stores condition inside the name — "Apple iPhone 12
/// (Refurbished)", "Galaxy S24 - New" — because that is how it reads on an
/// invoice. On a card the condition is already a chip beside the title, so
/// leaving it in the name says the same thing twice and costs the second line
/// of a title that is clamped to two.
///
/// Only the known condition words are removed, and only where they stand
/// alone: a phone genuinely called "Nothing Phone (2)" keeps its brackets, and
/// "Renewed Energy Powerbank" keeps its first word.
String displayName(Object? raw) {
  var name = '${raw ?? ''}'.trim();
  if (name.isEmpty) return '';

  const conditions =
      r'new|used|refurbished|renewed|pre-?owned|second ?hand|open ?box';
  final patterns = [
    // "(Refurbished)" or "[New]", anywhere in the name.
    RegExp(r'\s*[(\[](?:' + conditions + r')[)\]]', caseSensitive: false),
    // A trailing " - Refurbished" or " · New".
    RegExp(r'\s*[-–·|]\s*(?:' + conditions + r')\s*$', caseSensitive: false),
  ];
  for (final p in patterns) {
    name = name.replaceAll(p, '');
  }
  return name.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
}
