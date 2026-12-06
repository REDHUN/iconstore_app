import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/screens/onboarding/onboarding_screen.dart';
import 'package:icon_customer/screens/splash/splash_screen.dart';

/// The onboarding scenes are cut out of four authored SVGs by
/// `tool/split_onboarding_svg.py`. These tests are what catches a bad cut: a
/// layer that was never written, or one the renderer cannot parse.
void main() {
  testWidgets('every onboarding layer is a declared asset that parses', (
    tester,
  ) async {
    final layers = onboardingLayers;
    expect(layers, isNotEmpty);

    for (final layer in layers) {
      final loader = SvgAssetLoader(layer.asset);
      final bytes = await loader.loadBytes(null);
      expect(bytes.lengthInBytes, greaterThan(0), reason: layer.asset);
    }
  });

  test('scene layers share one canvas, so nothing has to be re-placed', () {
    for (final layer in onboardingLayers) {
      expect(layer.center, const Offset(0.5, 0.5), reason: layer.asset);
      expect(layer.widthFactor, 1, reason: layer.asset);
      // A cut-out piece sits off-centre in its file; without a pivot it would
      // scale and spin about the canvas instead of about itself.
      expect(layer.pivot, isNotNull, reason: layer.asset);
    }
  });

  testWidgets('the splash GIF is there and the hand-over matches its length', (
    tester,
  ) async {
    // Decoding is real engine work, so it needs real async: the test
    // binding's fake clock would never let the codec finish.
    int? frames;
    var total = Duration.zero;
    await tester.runAsync(() async {
      final data = await rootBundle.load(splashMarkAsset);
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      frames = codec.frameCount;
      for (var i = 0; i < codec.frameCount; i++) {
        total += (await codec.getNextFrame()).duration;
      }
    });
    expect(frames, greaterThan(1), reason: 'should be animated');
    // If this fails the artwork was re-exported at a different length: move
    // splashLoopDuration to match, or the splash cuts the mark off mid-pass.
    expect(total, splashLoopDuration);
  });

  testWidgets('the splash ground matches the artwork, which is opaque', (
    tester,
  ) async {
    // This is the trap: the mark looks like line art, but it carries its own
    // background rather than alpha. Tinting it would flood the frame, and a
    // screen behind it in any other colour shows it as a square.
    int? alphaOfCorner;
    int? groundArgb;
    var transparentPixels = 0;

    await tester.runAsync(() async {
      final data = await rootBundle.load(splashMarkAsset);
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      final frame = await codec.getNextFrame();
      final bytes = await frame.image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      final px = bytes!.buffer.asUint8List();
      for (var i = 3; i < px.length; i += 4) {
        if (px[i] != 255) transparentPixels++;
      }
      alphaOfCorner = px[3];
      groundArgb = 0xFF000000 | (px[0] << 16) | (px[1] << 8) | px[2];
      codec.dispose();
    });

    expect(transparentPixels, 0, reason: 'artwork is opaque; do not tint it');
    expect(alphaOfCorner, 255);
    // If this fails the artwork was re-exported on a different background:
    // move splashGround to match, or the mark shows as a square.
    expect(groundArgb, splashGround.toARGB32());
  });
}
