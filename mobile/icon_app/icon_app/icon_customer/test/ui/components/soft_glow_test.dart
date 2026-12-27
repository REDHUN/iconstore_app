import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/ui/components/components.dart';
import 'package:lottie/lottie.dart';

import '../../support/components.dart';

/// Fails every read, as a build that shipped without the files would.
class _EmptyBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      throw FlutterError('Unable to load asset: $key');
}

const _card = SizedBox(height: 190, width: 164, child: Text('phone'));

/// Lets the file be read, then lays out the frame that shows it.
Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 60)),
  );
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

bool _moving(WidgetTester tester) => tester.hasRunningAnimations;

void main() {
  setUpAll(loadAppFonts);
  setUp(Lottie.cache.clear);

  test('only the five card lights can come from the server', () {
    expect(GlowLight.fromServer('orange'), GlowLight.orange);
    expect(GlowLight.fromServer('mint'), GlowLight.mint);
    for (final value in [null, '', false, 'purple', 'warmDark', 'blueDark']) {
      expect(GlowLight.fromServer(value), isNull, reason: '$value');
    }
  });

  testWidgets('no light draws the child and nothing else', (tester) async {
    await pumpComponent(tester, const SoftGlow(light: null, child: _card));
    await _settle(tester);
    expect(find.text('phone'), findsOneWidget);
    expect(find.byType(Lottie), findsNothing);
    expect(find.byType(LottieBuilder), findsNothing);
    expect(_moving(tester), isFalse);
  });

  testWidgets('every light has a file, and it moves', (tester) async {
    for (final light in GlowLight.values) {
      await pumpComponent(tester, SoftGlow(light: light, child: _card));
      await _settle(tester);
      expect(find.byType(RawLottie), findsOneWidget, reason: light.name);
      expect(_moving(tester), isTrue, reason: light.name);
    }
  });

  testWidgets('reduced motion shows the light, still', (tester) async {
    await pumpComponent(
      tester,
      const SoftGlow(light: GlowLight.orange, child: _card),
      reducedMotion: true,
    );
    await _settle(tester);
    expect(find.byType(RawLottie), findsOneWidget);
    expect(_moving(tester), isFalse);
  });

  testWidgets('a missing file leaves the child as it was', (tester) async {
    await pumpComponent(
      tester,
      DefaultAssetBundle(
        bundle: _EmptyBundle(),
        child: const SoftGlow(light: GlowLight.orange, child: _card),
      ),
    );
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('phone'), findsOneWidget);
    expect(find.byType(RawLottie), findsNothing);
    expect(tester.getSize(find.byType(SoftGlow)), const Size(164, 190));
    expect(_moving(tester), isFalse);
  });

  testWidgets('it stops off screen and starts again on the way back', (
    tester,
  ) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await pumpComponent(
      tester,
      SingleChildScrollView(
        controller: scroll,
        child: const Column(
          children: [
            SoftGlow(light: GlowLight.lilac, child: _card),
            SizedBox(height: 3000),
          ],
        ),
      ),
    );
    await _settle(tester);
    expect(_moving(tester), isTrue);

    scroll.jumpTo(1500);
    await tester.pump();
    await tester.pump();
    expect(_moving(tester), isFalse);

    scroll.jumpTo(0);
    await tester.pump();
    await tester.pump();
    expect(_moving(tester), isTrue);
  });

  testWidgets('it stops while the app is in the background', (tester) async {
    await pumpComponent(
      tester,
      const SoftGlow(light: GlowLight.green, child: _card),
    );
    await _settle(tester);
    expect(_moving(tester), isTrue);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(_moving(tester), isFalse);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(_moving(tester), isTrue);
  });

  testWidgets('it stops on a tab that is not showing', (tester) async {
    final showing = ValueNotifier(true);
    addTearDown(showing.dispose);
    await pumpComponent(
      tester,
      ValueListenableBuilder(
        valueListenable: showing,
        builder: (_, enabled, child) =>
            TickerMode(enabled: enabled, child: child!),
        child: const SoftGlow(light: GlowLight.coral, child: _card),
      ),
    );
    await _settle(tester);
    expect(_moving(tester), isTrue);
    showing.value = false;
    await tester.pump();
    expect(_moving(tester), isFalse);
  });

  testWidgets('it takes no taps and says nothing', (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await pumpComponent(
      tester,
      GestureDetector(
        onTap: () => taps++,
        child: const SoftGlow(light: GlowLight.orange, child: _card),
      ),
    );
    await _settle(tester);
    await tester.tapAt(tester.getCenter(find.byType(SoftGlow)));
    expect(taps, 1);
    expect(find.bySemanticsLabel('phone'), findsOneWidget);
    semantics.dispose();
  });
}
