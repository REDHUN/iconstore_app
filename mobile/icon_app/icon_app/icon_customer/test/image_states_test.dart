import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/theme.dart';
import 'package:icon_customer/common/widgets/common.dart';
import 'package:icon_customer/common/widgets/shimmer.dart';

/// Loading and failure states for remote images.
///
/// In widget tests HTTP requests all come back as 400 and never leave the
/// machine, so a real URL lands on the error path — exactly the state a phone
/// on a bad connection sees.
void main() {
  Widget host(Widget child) => MaterialApp(
    theme: buildTheme(),
    home: Scaffold(body: child),
  );

  // NetImage caches through CachedNetworkImageProvider, which asks
  // path_provider for a scratch directory. That plugin has no implementation
  // in a widget test, and the MissingPluginException it throws masks the state
  // under test, so point it at a real temporary directory.
  //
  // One directory for the whole file, not one per test: the cache manager is a
  // singleton that holds on to the first path it is given, so tearing the
  // directory down between tests left it pointing at nothing.
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory cacheDir;
  setUpAll(() {
    cacheDir = Directory.systemTemp.createTempSync('icon_netimage_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => cacheDir.path,
        );
  });
  tearDownAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          null,
        );
    if (cacheDir.existsSync()) {
      try {
        cacheDir.deleteSync(recursive: true);
      } on FileSystemException {
        // The cache manager may still hold a handle; the OS cleans it up.
      }
    }
  });

  /// Lets the image provider's real async work run, then pumps the result in.
  /// The load fails over more than one turn of the event loop, so one pass is
  /// not enough to reach the error state.
  Future<void> settleImage(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)),
      );
      await tester.pump(const Duration(milliseconds: 300));
      if (find.byType(PhoneMock).evaluate().isNotEmpty) break;
    }
    // The cache manager parks a housekeeping timer behind it; run the clock
    // past that so the binding does not report it pending at teardown.
    await tester.pump(const Duration(seconds: 11));
  }

  testWidgets('a full-bleed image falls back to a plain panel', (tester) async {
    // Driven through the no-url path, which reaches the very same fallback the
    // error path does. A failing URL left this assertion passing while the
    // image was merely still loading, which proved nothing.
    await tester.pumpWidget(
      host(
        const SizedBox(
          height: 172,
          child: NetImage(
            '',
            height: double.infinity,
            fit: BoxFit.cover,
            bleed: true,
          ),
        ),
      ),
    );
    await tester.pump();

    // A banner must never fall back to a phone outline: it is artwork, not
    // a product shot. It gets a plain panel instead.
    expect(find.byType(PhoneMock), findsNothing);
    expect(find.byType(ColoredBox), findsAtLeastNWidgets(1));
    expect(tester.takeException(), isNull);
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
    await settleImage(tester);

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
