import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/screens/shop/models/home_layout_model.dart';
import 'package:icon_customer/screens/shop/widgets/hero_carousel.dart';
import 'package:icon_customer/theme/theme.dart';

import '../../support/components.dart';
import '../../support/home_layouts.dart';

const _colors = AppPalette.midnightNavyTangerineLight;
const _hold = Duration(seconds: 5);

List<HeroSlide> _slides([List<Map<String, dynamic>>? items]) =>
    HeroSlide.of(HomeSectionModel.fromJson(heroSection(items: items)), _colors);

Future<ValueNotifier<int>> _pump(
  WidgetTester tester, {
  List<HeroSlide>? slides,
  double width = 412,
  double textScale = 1,
  bool reducedMotion = false,
  ValueChanged<NavActionModel>? onAction,
}) async {
  final current = ValueNotifier(0);
  addTearDown(current.dispose);
  await pumpComponent(
    tester,
    HeroCarousel(
      slides: slides ?? _slides(),
      hold: _hold,
      current: current,
      onAction: onAction ?? (_) {},
    ),
    width: width,
    height: 915,
    textScale: textScale,
    reducedMotion: reducedMotion,
    palette: _colors,
    padding: EdgeInsets.zero,
  );
  return current;
}

/// Long enough for one hold and the move after it.
Future<void> _wait(WidgetTester tester, Duration time) async {
  for (
    var t = Duration.zero;
    t < time;
    t += const Duration(milliseconds: 100)
  ) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _end(WidgetTester tester) => tester.pumpWidget(const SizedBox());

void main() {
  setUpAll(loadAppFonts);

  test('a slide says only what the server sent', () {
    final [first, second, third] = _slides();
    expect(first.button, 'Shop now');
    // Words with nowhere to go are not a button.
    expect(second.button, isNull);
    expect(second.opens, isFalse);
    expect(third.subtitle, isNull);
    expect(third.button, isNull);
    expect(third.imageUrl, isNull);
    expect(third.whole, isFalse);
  });

  test('the look survives the copy kept on the phone', () {
    final kept = HomeSectionModel.fromJson(
      HomeSectionModel.fromJson(heroSection()).toJson(),
    );
    expect(kept.config.displayStyle, 'hero_card');
    expect(
      HomeSectionModel.fromJson(bannerSection()).config.displayStyle,
      isNull,
    );
  });

  testWidgets('it moves every five seconds and goes round', (tester) async {
    final current = await _pump(tester);
    for (final next in [1, 2, 0]) {
      await _wait(tester, const Duration(milliseconds: 5600));
      expect(current.value, next);
    }
    await _end(tester);
  });

  testWidgets('a finger on it holds it, and lifting starts the count again', (
    tester,
  ) async {
    final current = await _pump(tester);
    await _wait(tester, const Duration(seconds: 3));
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(PageView)),
    );
    await _wait(tester, const Duration(seconds: 12));
    expect(current.value, 0);
    await finger.moveBy(const Offset(0, 40));
    await finger.up();
    await _wait(tester, const Duration(seconds: 4));
    expect(current.value, 0);
    await _wait(tester, const Duration(seconds: 2));
    expect(current.value, 1);
    await _end(tester);
  });

  testWidgets('reduced motion: it stands still, and can still be swiped', (
    tester,
  ) async {
    final current = await _pump(tester, reducedMotion: true);
    await _wait(tester, const Duration(seconds: 12));
    expect(current.value, 0);
    await tester.fling(find.byType(PageView), const Offset(-200, 0), 900);
    await tester.pumpAndSettle();
    expect(current.value, 1);
    await _end(tester);
  });

  testWidgets('it can be swiped back from the first card to the last', (
    tester,
  ) async {
    final current = await _pump(tester, reducedMotion: true);
    await tester.fling(find.byType(PageView), const Offset(200, 0), 900);
    await tester.pumpAndSettle();
    expect(current.value, 2);
    expect(find.text('Find your next phone'), findsOneWidget);
    await _end(tester);
  });

  testWidgets('one card is not a carousel', (tester) async {
    final current = await _pump(
      tester,
      slides: _slides([
        {'headline': 'Only this', 'cta_label': 'Go', 'action': 'products'},
      ]),
    );
    await _wait(tester, const Duration(seconds: 12));
    expect(current.value, 0);
    expectNoOverflow(tester);
    await _end(tester);
  });

  testWidgets('the button and the card open the same thing', (tester) async {
    final opened = <String>[];
    await _pump(tester, onAction: (a) => opened.add(a.type));
    await tester.tap(find.text('Shop now'));
    await tester.tapAt(tester.getCenter(find.byType(PageView)));
    await tester.pump();
    expect(opened, ['products', 'products']);
    await _end(tester);
  });

  testWidgets('a card with no picture is navy with the logo', (tester) async {
    await _pump(tester);
    final logo = find.descendant(
      of: find.byType(PageView),
      matching: find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName.endsWith('icon_logo.png'),
      ),
    );
    expect(logo, findsWidgets);
    final ground = tester.widget<ColoredBox>(
      find.ancestor(of: logo.first, matching: find.byType(ColoredBox)).first,
    );
    expect(ground.color, _colors.surfaceInverse);
    await _end(tester);
  });

  for (final width in [360.0, 412.0]) {
    for (final scale in [1.0, 1.6, 2.0]) {
      testWidgets(
        'long words fit $width wide at ${scale}x, and the height does '
        'not change from card to card',
        (tester) async {
          final current = await _pump(
            tester,
            width: width,
            textScale: scale,
            reducedMotion: true,
            slides: _slides([
              {
                'headline':
                    'A headline that somebody made far too long for this',
                'subtitle':
                    'And a sentence that is longer than the line it is on.',
                'cta_label': 'A button with a great many words on it',
                'action': {'type': 'products'},
              },
              {'headline': 'Short'},
            ]),
          );
          expectNoOverflow(tester);
          final before = tester.getSize(find.byType(HeroCarousel));
          await tester.fling(find.byType(PageView), const Offset(-200, 0), 900);
          await tester.pumpAndSettle();
          expect(current.value, 1);
          expect(tester.getSize(find.byType(HeroCarousel)), before);
          expectNoOverflow(tester);
          await _end(tester);
        },
      );
    }
  }
}
