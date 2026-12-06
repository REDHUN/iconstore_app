import 'package:intl/intl.dart';

final _inr = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);

String inr(num? value) => _inr.format(value ?? 0);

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
