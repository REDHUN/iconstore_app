import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/screens/login/login_input.dart';

/// "98765 |43210" and back: the bar is the cursor.
TextEditingValue _value(String drawn) => TextEditingValue(
  text: drawn.replaceFirst('|', ''),
  selection: TextSelection.collapsed(offset: drawn.indexOf('|')),
);
String _drawn(TextEditingValue value) =>
    value.text.replaceRange(value.selection.start, value.selection.end, '|');

/// [text] typed or pasted at the cursor.
TextEditingValue _with(TextEditingValue at, String text) {
  final start = at.selection.start;
  return TextEditingValue(
    text: at.text.replaceRange(start, at.selection.end, text),
    selection: TextSelection.collapsed(offset: start + text.length),
  );
}

TextEditingValue _backspace(TextEditingValue at) {
  final start = at.selection.start;
  return TextEditingValue(
    text: at.text.replaceRange(start - 1, start, ''),
    selection: TextSelection.collapsed(offset: start - 1),
  );
}

void main() {
  test('the ten digits of every way a number is written', () {
    for (final written in [
      '9876543210',
      '98765 43210',
      '+91 98765 43210',
      '+91-98765-43210',
      '919876543210',
      '00919876543210',
      '098765 43210',
      '+91 098765 43210',
    ]) {
      expect(mobileDigits(written), '9876543210', reason: written);
    }
    // One that begins with 91 is not a country code.
    expect(mobileDigits('9198765432'), '9198765432');
    expect(mobileDigits('98765'), '98765');
    expect(mobileDigits(''), '');
  });

  group('the number field', () {
    const formatter = MobileNumberFormatter();
    String type(String from, String text) {
      var now = _value(from);
      for (final key in text.split('')) {
        now = formatter.formatEditUpdate(now, _with(now, key));
      }
      return _drawn(now);
    }

    String paste(String from, String text) {
      final now = _value(from);
      return _drawn(formatter.formatEditUpdate(now, _with(now, text)));
    }

    String back(String from) {
      final now = _value(from);
      return _drawn(formatter.formatEditUpdate(now, _backspace(now)));
    }

    test('has a space after five digits', () {
      expect(type('|', '98765'), '98765|');
      expect(type('|', '987654'), '98765 4|');
      expect(type('|', '9876543210'), '98765 43210|');
    });

    test('keeps the cursor where it was', () {
      expect(back('987|65 43210'), '98|654 3210');
      expect(type('98|654 3210', '1'), '981|65 43210');
      expect(type('9876|4 321', '5'), '98765| 4321');
      expect(type('98765| 4321', '0'), '98765 0|4321');
    });

    test('the space is not in the way of deleting', () {
      expect(back('98765 |43210'), '9876|4 3210');
      expect(back('98765 4|'), '98765|');
    });

    test('an eleventh digit has no room', () {
      expect(type('98765 43210|', '9'), '98765 43210|');
      expect(type('98|765 43210', '1'), '98|765 43210');
    });

    test('a 0 in front goes when the number is whole', () {
      expect(type('|', '09876543210'), '98765 43210|');
    });

    test('a pasted number is taken whole, whatever stood there', () {
      expect(paste('|', '+91 98765 43210'), '98765 43210|');
      expect(paste('|', '098765 43210'), '98765 43210|');
      expect(paste('12|3', '+919876543210'), '98765 43210|');
      expect(paste('11111 11111|', '98765 43210'), '98765 43210|');
    });

    test('a number the phone fills in has no cursor before it', () {
      expect(
        formatter
            .formatEditUpdate(
              TextEditingValue.empty,
              const TextEditingValue(text: '+91 98765 43210'),
            )
            .text,
        '98765 43210',
      );
    });
  });

  test('a pasted code is taken out of the words round it', () {
    const formatter = LoginCodeFormatter();
    String paste(String from, String text) {
      final now = _value(from);
      return _drawn(formatter.formatEditUpdate(now, _with(now, text)));
    }

    expect(paste('|', '482913'), '482913|');
    expect(paste('48|', '482 913'), '482913|');
    expect(paste('|', 'Your iCON code is 482913.'), '482913|');
    expect(paste('48|', '2'), '482|');
    expect(paste('482913|', '7'), '482913|');
  });
}
