import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/design/icon_navigation.dart';

/// The read-only search bar rotates through suggestions. The first version
/// cross-faded the outgoing and incoming phrase over the same 300ms window,
/// so for roughly a third of a second in every 2.6s cycle the store home's
/// most prominent control showed two legible labels painted on top of each
/// other ("Search OnePlus" over "Search Samsung").
///
/// The hint now sequences the two halves: the outgoing phrase is gone before
/// the incoming one starts to appear. These tests walk the transition frame
/// by frame and assert the two are never legible at the same time.
void main() {
  const suggestions = ['Search iPhone', 'Search Samsung', 'Search OnePlus'];

  Future<void> pumpBar(WidgetTester tester) => tester.pumpWidget(
    const MaterialApp(
      home: Scaffold(
        body: IconSearchBar(readOnly: true, suggestions: suggestions),
      ),
    ),
  );

  /// The opacity actually applied to [text] by the fade transitions above it.
  double opacityOf(WidgetTester tester, Finder text) {
    return tester
        .widgetList<FadeTransition>(
          find.ancestor(of: text, matching: find.byType(FadeTransition)),
        )
        .fold<double>(1.0, (acc, f) => acc * f.opacity.value);
  }

  testWidgets('two hints are never legible at once', (tester) async {
    await pumpBar(tester);
    expect(find.text(suggestions[0]), findsOneWidget);

    // Cross the 2.6s hold into the transition, then step through it.
    await tester.pump(const Duration(milliseconds: 2600));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 20));

      final legible = suggestions
          .map((s) => find.text(s))
          .where((f) => f.evaluate().isNotEmpty)
          .where((f) => opacityOf(tester, f) > 0.1)
          .length;

      expect(
        legible,
        lessThanOrEqualTo(1),
        reason: 'frame $i painted $legible hints over 0.1 opacity',
      );
    }
    await tester.pumpAndSettle();
  });

  testWidgets('the hint is not clipped at a large text scale', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: MaterialApp(
          home: Scaffold(
            body: IconSearchBar(readOnly: true, suggestions: suggestions),
          ),
        ),
      ),
    );
    await tester.pump();

    // The painted line must fit inside whatever box lays it out: the old
    // fixed 20dp SizedBox sliced the descenders off at this scale.
    final textSize = tester.getSize(find.text(suggestions[0]).first);
    expect(textSize.height, greaterThan(20.0));
  });
}
