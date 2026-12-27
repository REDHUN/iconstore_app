import 'package:flutter/services.dart';

import '../../theme/theme.dart';

const _numberDigits = 10;

/// After how many digits an Indian mobile number has its space.
const _spaceAfter = 5;

String _digits(String text) => text.replaceAll(RegExp('[^0-9]'), '');

/// The ten digits of a mobile number, or as many of them as there are.
///
/// A phone fills in, and people copy, `+91 98765 43210` and `098765 43210` as
/// well: what comes before the number is left out, not the end of it.
String mobileDigits(String text) {
  final country = text.trimLeft().startsWith('+91');
  var digits = _digits(text);
  if (country) {
    digits = digits.substring(2);
  } else if (digits.length > _numberDigits) {
    if (digits.startsWith('0091')) {
      digits = digits.substring(4);
    } else if (digits.startsWith('91') && digits.length >= _numberDigits + 2) {
      digits = digits.substring(2);
    }
  }
  while (digits.length > _numberDigits && digits.startsWith('0')) {
    digits = digits.substring(1);
  }
  return digits.length > _numberDigits
      ? digits.substring(0, _numberDigits)
      : digits;
}

bool isWholeMobile(String digits) => digits.length == _numberDigits;

/// "98765 43210", as it is read out.
String mobileWords(String digits) => digits.length <= _spaceAfter
    ? digits
    : '${digits.substring(0, _spaceAfter)} ${digits.substring(_spaceAfter)}';

/// What was typed or pasted into [old] to make [now].
String _added(TextEditingValue old, TextEditingValue now) {
  final at = old.selection;
  if (!at.isValid) return now.text;
  final end = now.text.length - (old.text.length - at.end);
  return at.start <= end && at.start <= now.text.length
      ? now.text.substring(at.start, end)
      : '';
}

/// Keeps the space in a mobile number, and the cursor beside the digit it was
/// beside.
class MobileNumberFormatter extends TextInputFormatter {
  const MobileNumberFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final before = _digits(oldValue.text);
    final raw = _digits(newValue.text);

    // A whole number that is pasted takes the place of what was there.
    final added = mobileDigits(_added(oldValue, newValue));
    if (isWholeMobile(added)) return _at(added, _numberDigits);

    // Only the space was deleted: the digit on that side of it was meant.
    if (raw == before && newValue.text.length < oldValue.text.length) {
      final back =
          oldValue.selection.baseOffset > newValue.selection.baseOffset;
      final at = back ? _spaceAfter - 1 : _spaceAfter;
      if (at < raw.length) return _at(raw.replaceRange(at, at + 1, ''), at);
    }

    final digits = mobileDigits(newValue.text);
    // There is no room for one more: typing in the middle must not push the
    // last digit out. A 0 in front makes room by going.
    if (isWholeMobile(before) &&
        raw.length > _numberDigits &&
        !raw.startsWith('0')) {
      return oldValue;
    }

    final cursor = newValue.selection.isValid
        ? newValue.selection.extentOffset
        : newValue.text.length;
    final after = _digits(newValue.text.substring(cursor)).length;
    return _at(digits, digits.length - after);
  }

  /// [digits] with their space, and the cursor behind the first [passed].
  TextEditingValue _at(String digits, int passed) {
    final cursor = passed.clamp(0, digits.length);
    return TextEditingValue(
      text: mobileWords(digits),
      selection: TextSelection.collapsed(
        offset: cursor + (cursor > _spaceAfter ? 1 : 0),
      ),
    );
  }
}

/// Six digits and nothing else. A code that is pasted is taken out of the words
/// round it, and takes the place of what was there.
class LoginCodeFormatter extends TextInputFormatter {
  const LoginCodeFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final added = _digits(_added(oldValue, newValue));
    var digits = added.length >= AppLogin.digits
        ? added
        : _digits(newValue.text);
    if (digits.length > AppLogin.digits) {
      if (added.length < AppLogin.digits) return oldValue;
      digits = digits.substring(0, AppLogin.digits);
    }
    // The cursor is not shown, so it is always where the next digit goes.
    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}
