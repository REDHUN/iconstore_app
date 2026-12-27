import 'package:flutter/foundation.dart';

import '../../core/format.dart';
import '../search/search_filters.dart' show BudgetBand;

/// What a list of phones is narrowed to by its price, as the server is asked for
/// it: from [min] to [max], both included.
@immutable
class PhoneBudget {
  final double? min;
  final double? max;

  const PhoneBudget._(this.min, this.max);

  /// Null when there is no limit at either side. Nought is none: that is how Odoo
  /// writes a price nobody has filled in.
  static PhoneBudget? of(double? min, double? max) {
    final least = (min ?? 0) > 0 ? min : null;
    final most = (max ?? 0) > 0 ? max : null;
    return least == null && most == null ? null : PhoneBudget._(least, most);
  }

  /// A band goes up to its highest price without having it; the server has it too.
  factory PhoneBudget.band(BudgetBand band) => PhoneBudget._(
    band.min?.toDouble(),
    band.max == null ? null : band.max! - 1.0,
  );

  /// The band that this is, or null for one that somebody chose in Odoo. There a
  /// band ends on its round number.
  BudgetBand? get band {
    for (final band in BudgetBand.all) {
      if (min == band.min?.toDouble() &&
          (max == band.max?.toDouble() ||
              (band.max != null && max == band.max! - 1.0))) {
        return band;
      }
    }
    return null;
  }

  String get label {
    if (band case final band?) return band.label;
    return switch ((min, max)) {
      (final min?, final max?) => '${inr(min)} to ${inr(max)}',
      (final min?, null) => '${inr(min)} and above',
      (_, final max) => 'Up to ${inr(max)}',
    };
  }

  /// "Under ₹20,000" is one choice, whichever way it ends.
  @override
  bool operator ==(Object other) =>
      other is PhoneBudget && other.label == label;

  @override
  int get hashCode => label.hashCode;
}
