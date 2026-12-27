import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/ui/components/components.dart';
import 'package:lottie/lottie.dart';

import '../../support/components.dart';

class _EmptyBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      throw FlutterError('Unable to load asset: $key');
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 200)),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  setUpAll(loadAppFonts);
  // Both keep what they have read, which would hand a test about a missing file
  // the copy the test before it loaded.
  setUp(() {
    Lottie.cache.clear();
    svg.cache.clear();
  });

  for (final motion in GlyphMotion.values) {
    testWidgets('${motion.name} moves once and stops', (tester) async {
      var taps = 0;
      await pumpComponent(
        tester,
        MotionGlyphButton(
          motion: motion,
          semanticLabel: 'Name',
          onPressed: () => taps++,
        ),
      );
      await _settle(tester);
      expect(tester.hasRunningAnimations, isFalse);

      await tester.tap(find.byType(MotionGlyphButton));
      await tester.pump();
      expect(taps, 1);
      expect(tester.hasRunningAnimations, isTrue);
      // The still icon is under it the whole time.
      expect(find.byType(AppIcon), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });
  }

  testWidgets('with no files it is still a button with an icon in it', (
    tester,
  ) async {
    var taps = 0;
    await pumpComponent(
      tester,
      DefaultAssetBundle(
        bundle: _EmptyBundle(),
        child: MotionGlyphButton(
          motion: GlyphMotion.bag,
          semanticLabel: 'Bag',
          count: 2,
          onPressed: () => taps++,
        ),
      ),
    );
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.byIcon(AppGlyph.bag.fallback), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.byType(MotionGlyphButton));
    await tester.pump(const Duration(milliseconds: 200));
    expect(taps, 1);
  });

  testWidgets('reduced motion: the tap works and nothing moves', (
    tester,
  ) async {
    var taps = 0;
    await pumpComponent(
      tester,
      MotionGlyphButton(
        motion: GlyphMotion.bell,
        semanticLabel: 'Notifications',
        onPressed: () => taps++,
      ),
      reducedMotion: true,
    );
    await _settle(tester);
    await tester.tap(find.byType(MotionGlyphButton));
    await tester.pump();
    expect(taps, 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('every supplied icon file can be read and drawn', (tester) async {
    await pumpComponent(
      tester,
      Wrap(children: [for (final g in AppGlyph.values) AppIcon(g)]),
    );
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(Icon), findsNothing);
  });
}
