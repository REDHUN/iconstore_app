import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/common.dart';

/// [Pill] is laid out inside a [Wrap] in six places (storage and age on the
/// post-listing form, the marketplace filter sheet, the sell booking screen,
/// the booking time slots and the device picker).
///
/// A [Container] that is given an `alignment` expands to fill the width it is
/// offered, and [Wrap] offers each child the whole line. That combination made
/// every chip full-width, so the Wrap stacked them one per row — the time-slot
/// picker and the storage picker both rendered as a column of giant pills.
/// These tests pin the contract: a chip is as wide as its label, and several
/// chips share a row.
void main() {
  Future<void> pumpChips(WidgetTester tester, List<String> labels) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final l in labels) Pill(l, onTap: () {}),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('a chip is only as wide as its label', (tester) async {
    await pumpChips(tester, ['4 / 64 GB', '6 / 128 GB', '8 / 256 GB']);
    await tester.pumpAndSettle();

    final rowWidth = tester.getSize(find.byType(Wrap)).width;
    for (final label in ['4 / 64 GB', '6 / 128 GB', '8 / 256 GB']) {
      final width = tester
          .getSize(
            find.ancestor(of: find.text(label), matching: find.byType(Pill)),
          )
          .width;
      expect(
        width,
        lessThan(rowWidth / 2),
        reason: '"$label" should hug its label, not fill the row',
      );
    }
  });

  testWidgets('a short label keeps the 48dp tap floor', (tester) async {
    await pumpChips(tester, ['All']);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(Pill)).height, 48.0);
  });

  testWidgets('several chips share one row', (tester) async {
    await pumpChips(tester, ['All', 'Apple', 'Samsung']);
    await tester.pumpAndSettle();

    final tops = ['All', 'Apple', 'Samsung']
        .map(
          (l) => tester
              .getTopLeft(
                find.ancestor(
                  of: find.text(l),
                  matching: find.byType(Pill),
                ),
              )
              .dy,
        )
        .toSet();
    expect(tops, hasLength(1), reason: 'chips should wrap, not stack');
  });
}
