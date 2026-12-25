import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/components.dart';

import '../../support/components.dart';
import '../../support/home_layouts.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the first is the large card and the rest are tiles', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final opened = await pumpSection(tester, serviceSection());
    final button = find.widgetWithText(PillButton, 'Check its value');
    expect(button, findsOneWidget);
    await tester.tap(button);
    await tester.tap(find.bySemanticsLabel(RegExp('^Repair')));
    await tester.tap(find.bySemanticsLabel(RegExp('^Market')));
    expect(opened.map((a) => a.screen), ['sell', 'repair', 'market']);
    expect(
      tester.getTopLeft(find.text('Repair')).dy,
      tester.getTopLeft(find.text('Market')).dy,
    );
    handle.dispose();
  });

  testWidgets('dragging a row up in the admin panel makes it the large one', (
    tester,
  ) async {
    final items = (serviceSection()['items'] as List)
        .cast<Map<String, dynamic>>();
    await pumpSection(tester, serviceSection(items: items.reversed.toList()));
    expect(
      tester.getTopLeft(find.text('Market')).dy,
      lessThan(tester.getTopLeft(find.text('Sell your old phone')).dy),
    );
    expect(tester.widget<AppIcon>(find.byType(AppIcon).first), isNotNull);
    expectNoOverflow(tester);
  });

  testWidgets('a card with no button of its own opens as a whole', (
    tester,
  ) async {
    final opened = await pumpSection(
      tester,
      serviceSection(
        items: [
          {
            'title': 'Sell your old phone',
            'action': {'type': 'screen', 'screen': 'sell'},
          },
        ],
      ),
    );
    expect(find.byType(PillButton), findsNothing);
    await tester.tap(find.byType(AppPressableCard));
    expect(opened.single.screen, 'sell');
  });

  testWidgets('one, two, three or six of them all fit', (tester) async {
    final items = (serviceSection()['items'] as List)
        .cast<Map<String, dynamic>>();
    final many = [...items, ...items];
    for (final count in [1, 2, 3, 6]) {
      for (final scale in [1.0, 1.6]) {
        await pumpSection(
          tester,
          serviceSection(items: many.take(count).toList()),
          width: 360,
          textScale: scale,
        );
        expectNoOverflow(tester);
      }
    }
    await pumpSection(tester, serviceSection(items: []));
    expect(find.text('More from iCON'), findsNothing);
  });

  testWidgets('the large card is 172 high in the drawing', (tester) async {
    await pumpSection(tester, serviceSection());
    expect(
      tester.getSize(find.byType(SoftGlow).first).height,
      closeTo(AppHome.service, 2),
    );
  });
}
