import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/format.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/components.dart';

import '../support/components.dart';

void main() {
  setUpAll(loadAppFonts);

  final text = AppTextStyles.of(AppPalette.midnightNavyTangerineLight);

  test('every price is set in Inter, which has a rupee sign', () {
    for (final style in [
      text.price,
      text.priceLarge,
      text.priceSmall,
      text.priceWas,
      text.displayHero,
    ]) {
      expect(style.fontFamily, AppTextStyles.textFamily);
    }
  });

  test('every heading is Instrument Sans 600, falling back to Inter', () {
    for (final style in [
      text.display,
      text.title,
      text.flowTitle,
      text.titleSmall,
      text.section,
      text.sectionSmall,
      text.cardTitle,
    ]) {
      expect(style.fontFamily, 'Instrument Sans');
      expect(style.fontWeight?.value, 600);
      expect(style.fontFamilyFallback, contains(AppTextStyles.textFamily));
    }
  });

  testWidgets('a price block never uses the heading face, at any size', (
    tester,
  ) async {
    for (final size in PriceSize.values) {
      await pumpComponent(tester, PriceBlock(price: 118000, size: size));
      final style = tester.widget<Text>(find.text(inr(118000))).style!;
      expect(style.fontFamily, AppTextStyles.textFamily, reason: '$size');
    }
  });
}
