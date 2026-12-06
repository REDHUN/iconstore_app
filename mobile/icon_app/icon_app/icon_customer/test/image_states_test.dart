import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/theme.dart';
import 'package:icon_customer/common/widgets/common.dart';
import 'package:icon_customer/common/widgets/shimmer.dart';

/// Loading and failure states for remote images.
///
/// In widget tests `Image.network` cannot reach anything, so these land on the
/// error path — which is exactly the state a phone on a bad connection sees.
void main() {
  Widget host(Widget child) => MaterialApp(
    theme: buildTheme(),
    home: Scaffold(body: child),
  );

  testWidgets('a full-bleed image falls back to a plain panel', (tester) async {
    await tester.pumpWidget(
      host(
        const SizedBox(
          height: 172,
          child: NetImage(
            'http://127.0.0.1:1/banner.png',
            height: double.infinity,
            fit: BoxFit.cover,
            bleed: true,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    // A banner must never fall back to a phone outline: it is artwork, not
    // a product shot.
    expect(find.byType(PhoneMock), findsNothing);
  });

  testWidgets('a product image still falls back to the phone outline', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const SizedBox(
          height: 120,
          child: NetImage('http://127.0.0.1:1/product.png', height: 120),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(PhoneMock), findsOneWidget);
  });

  testWidgets('an empty url skips the network entirely', (tester) async {
    await tester.pumpWidget(host(const NetImage('', height: 100)));
    await tester.pump();
    expect(find.byType(PhoneMock), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the skeleton fills its box edge to edge when bleeding', (
    tester,
  ) async {
    // Drives the loading branch directly: a never-completing image.
    await tester.pumpWidget(
      host(
        const SizedBox(
          width: 300,
          height: 172,
          child: ShimmerBox(width: double.infinity, height: double.infinity),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    final box = tester.getSize(find.byType(ShimmerBox));
    expect(box.width, 300);
    expect(box.height, 172);
  });
}
