import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/ui/components/components.dart';

import '../../support/components.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('a banner is shown whole: the card has the artwork\'s ratio', (
    tester,
  ) async {
    for (final width in [360.0, 412.0]) {
      await pumpComponent(
        tester,
        const BannerCarousel(slides: [BannerSlide(semanticLabel: 'Offer')]),
        width: width,
        padding: EdgeInsets.zero,
      );
      final card = tester.getSize(find.byType(AppImagePanel));
      expect(card.width / card.height, moreOrLessEquals(2.1, epsilon: 0.01));
    }
  });
}
