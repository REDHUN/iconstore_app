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

  const two = BannerCarousel(
    slides: [
      BannerSlide(semanticLabel: 'First'),
      BannerSlide(semanticLabel: 'Second'),
    ],
  );
  int page(WidgetTester tester) =>
      tester.widget<PageView>(find.byType(PageView)).controller!.page!.round();

  Future<void> wait(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds * 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('it moves by itself, and not while it is touched', (
    tester,
  ) async {
    await pumpComponent(tester, two, width: 412, padding: EdgeInsets.zero);
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(PageView)),
    );
    await wait(tester, 12);
    expect(page(tester), 0);
    await finger.up();
    await wait(tester, 6);
    expect(page(tester), 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('it stands still under reduced motion', (tester) async {
    await pumpComponent(
      tester,
      two,
      width: 412,
      padding: EdgeInsets.zero,
      reducedMotion: true,
    );
    await wait(tester, 12);
    expect(page(tester), 0);
  });
}
