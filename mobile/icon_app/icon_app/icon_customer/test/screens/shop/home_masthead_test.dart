import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/screens/shop/widgets/hero_backdrop.dart';
import 'package:icon_customer/screens/shop/widgets/hero_carousel.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/components.dart';

import '../../support/components.dart';
import '../../support/home_layouts.dart';

final _page = find
    .byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    )
    .first;

/// How solid the navy behind the header is.
double _solid(WidgetTester tester) {
  final block = tester.widget<DecoratedBox>(
    find
        .descendant(
          of: find.byType(SliverPersistentHeader),
          matching: find.byType(DecoratedBox),
        )
        .first,
  );
  return (block.decoration as BoxDecoration).color!.a;
}

Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('a layout without any new field keeps today\'s banner', (
    tester,
  ) async {
    await pumpHome(tester, [bannerSection()]);
    expect(find.byType(BannerCarousel), findsOneWidget);
    expect(find.byType(HeroCarousel), findsNothing);
    expect(find.byType(HeroBackdrop), findsNothing);
    expect(_solid(tester), 1);
    expectNoOverflow(tester);
    await _end(tester);
  });

  testWidgets('hero_card puts the banner in the masthead', (tester) async {
    await pumpHome(tester, [heroSection()]);
    expect(find.byType(HeroCarousel), findsOneWidget);
    expect(find.byType(HeroBackdrop), findsOneWidget);
    expect(find.byType(BannerCarousel), findsNothing);
    expect(find.text('Look closer'), findsOneWidget);
    // Clear, so the picture's colour is what is behind the tabs.
    expect(_solid(tester), 0);
    await _end(tester);
  });

  testWidgets('the panel is the same blue with a hero and without', (
    tester,
  ) async {
    for (final first in [heroSection(), bannerSection()]) {
      await pumpHome(tester, [first]);
      final tabs = find.byType(FolderTabs);
      final panel = tester.widget<FolderTabs>(tabs).panel;
      expect(panel, AppMasthead.panel(AppPalette.midnightNavyTangerineLight));
      // Solid all the way down, so no photograph can change its colour.
      expect(panel!.colors.every((c) => c.a == 1), isTrue);
      await _end(tester);
    }
  });

  testWidgets('hero_card with no banners is an ordinary page', (tester) async {
    await pumpHome(tester, [heroSection(items: []), bannerSection()]);
    expect(find.byType(HeroCarousel), findsNothing);
    expect(find.byType(BannerCarousel), findsOneWidget);
    await _end(tester);
  });

  testWidgets('only the first section can be the hero', (tester) async {
    await pumpHome(tester, [bannerSection(), heroSection()]);
    expect(find.byType(HeroCarousel), findsNothing);
    expect(_solid(tester), 1);
    await _end(tester);
  });

  for (final width in [360.0, 412.0]) {
    for (final scale in [1.0, 1.6, 2.0]) {
      testWidgets(
        'scrolling $width wide at ${scale}x text leaves the condition '
        'tabs and the search',
        (tester) async {
          final tall = {
            'id': 9,
            'type': 'spacer_divider',
            'config': <String, dynamic>{},
          };
          await pumpHome(
            tester,
            [heroSection(), for (var i = 0; i < 80; i++) tall],
            width: width,
            textScale: scale,
          );
          expectNoOverflow(tester);
          expect(find.text('Marketplace'), findsOneWidget);

          tester.state<ScrollableState>(_page).position.jumpTo(300);
          await tester.pump();
          await tester.pump();
          expectNoOverflow(tester);

          expect(find.text('Marketplace'), findsNothing);
          expect(_solid(tester), 1);
          // Whole, and clear of the clock.
          final condition = tester.getRect(find.text('iCON Renewed'));
          final search = tester.getRect(find.byType(MastheadSearch));
          expect(condition.top, greaterThanOrEqualTo(36));
          expect(search.top, greaterThan(condition.bottom));
          await _end(tester);
        },
      );
    }
  }

  testWidgets('the bag shows its count, and there is no account button', (
    tester,
  ) async {
    await pumpHome(tester, [heroSection()], bagCount: 3);
    expect(find.bySemanticsLabel('Bag, 3 items'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.bySemanticsLabel('Account'), findsNothing);
    for (final button in tester.widgetList(find.byType(MotionGlyphButton))) {
      final size = tester.getSize(find.byWidget(button));
      expect(size.width, greaterThanOrEqualTo(AppSize.minTap));
      expect(size.height, greaterThanOrEqualTo(AppSize.minTap));
    }
    await _end(tester);
  });

  testWidgets('a folder tab asks for its section', (tester) async {
    final asked = <int>[];
    await pumpHome(tester, [heroSection()], onSelectSection: asked.add);
    await tester.tap(find.text('Marketplace'));
    await tester.tap(find.text('Repair'));
    expect(asked, [1, 2]);
    await _end(tester);
  });

  testWidgets('search, microphone and filters are three buttons', (
    tester,
  ) async {
    final pressed = <String>[];
    await pumpComponent(
      tester,
      MastheadSearch(
        onTap: () => pressed.add('search'),
        onVoice: () => pressed.add('voice'),
        onFilter: () => pressed.add('filter'),
      ),
      width: 360,
    );
    await tester.tap(find.bySemanticsLabel(MastheadSearch.hint));
    await tester.tap(find.bySemanticsLabel('Search by voice'));
    await tester.tap(find.bySemanticsLabel('Filters'));
    expect(pressed, ['search', 'voice', 'filter']);
    await _end(tester);
  });
}
