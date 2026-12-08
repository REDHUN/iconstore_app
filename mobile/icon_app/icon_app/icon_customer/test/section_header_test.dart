import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/design/icon_primitives.dart';

/// [IconSectionHeader] laid the title, the count and the gap before the
/// action out as three flex-1 children of one Row. Flex space is split
/// evenly, so the title was capped at roughly a third of the row however
/// short the count was: "Best deals today" rendered as "Best deals t..." on
/// an ordinary phone and "Shop by category" lost its last word at a 1.3x
/// text scale.
///
/// These tests measure the share of the row the title is allowed to take.
/// They are written against the share rather than against "is it
/// ellipsised", because the test font is far wider than the bundled Inter
/// and would truncate strings that fit perfectly on a device.
void main() {
  const rowWidth = 411.0; // a Pixel-class phone in dp

  Future<void> pumpHeader(
    WidgetTester tester,
    Widget header, {
    double width = rowWidth,
    double textScale = 1.0,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: Center(
              child: SizedBox(width: width, child: header),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  double titleWidth(WidgetTester tester, String title) =>
      tester.getSize(find.text(title)).width;

  testWidgets('a count beside the title does not cap the title at a third', (
    tester,
  ) async {
    await pumpHeader(
      tester,
      const IconSectionHeader('Best deals today', trailing: '31 phones'),
    );
    expect(find.text('31 phones'), findsOneWidget);
    expect(
      titleWidth(tester, 'Best deals today'),
      greaterThan(rowWidth * 0.45),
      reason: 'the title should take the space the count does not need',
    );
  });

  testWidgets('an action does not cap the title at a third', (tester) async {
    await pumpHeader(
      tester,
      IconSectionHeader(
        'Shop by category',
        actionLabel: 'See all',
        onAction: () {},
      ),
    );
    expect(
      titleWidth(tester, 'Shop by category'),
      greaterThan(rowWidth * 0.45),
      reason: 'the title should take everything the action does not need',
    );
  });

  testWidgets('a short title is never truncated', (tester) async {
    await pumpHeader(tester, const IconSectionHeader('Deals', trailing: '3'));
    expect(find.text('Deals'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('it does not overflow at 1.3x on a 320dp phone', (tester) async {
    await pumpHeader(
      tester,
      IconSectionHeader(
        'Shop by category',
        actionLabel: 'See all',
        onAction: () {},
      ),
      width: 320,
      textScale: 1.3,
    );
    expect(tester.takeException(), isNull);
  });
}
