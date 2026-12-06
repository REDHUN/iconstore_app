import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/format.dart';

void main() {
  test('formats rupees in Indian style', () {
    expect(inr(125000), '₹1,25,000');
  });
}
