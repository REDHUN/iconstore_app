import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/components.dart';

import '../../support/components.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<List<bool>> pump(WidgetTester tester, AppColors palette) async {
    final bars = <bool>[];
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(palette),
        home: NavySheetScaffold(
          topBar: (context, solid) {
            bars.add(solid);
            return Text('bar', style: context.text.label);
          },
          header: Builder(
            builder: (context) => SizedBox(
              height: 400,
              child: Text('on navy', style: context.text.flowTitle),
            ),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: Builder(
                builder: (context) => SizedBox(
                  height: 1500,
                  child: Text('on the sheet', style: context.text.section),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return bars;
  }

  Color ink(WidgetTester tester, String words) =>
      tester.widget<Text>(find.text(words)).style!.color!;

  testWidgets('text is light on the navy and dark on the sheet, in every '
      'palette', (tester) async {
    for (final option in AppPalette.all) {
      await pump(tester, option.colors);
      await tester.pumpAndSettle();
      expect(ink(tester, 'on navy'), option.colors.textOnInverse);
      expect(ink(tester, 'on the sheet'), option.colors.textPrimary);
    }
  });

  testWidgets('the bar turns solid when the sheet reaches it, and back', (
    tester,
  ) async {
    final bars = await pump(tester, AppPalette.midnightNavyTangerineLight);
    expect(bars.last, isFalse);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(bars.last, isFalse);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(bars.last, isTrue);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(bars.last, isFalse);
  });
}
