import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/common.dart';
import 'package:icon_customer/screens/repair_landing/widgets/repair_issue_grid.dart';
import 'package:icon_customer/screens/repair_landing/widgets/repair_phone_picker.dart';
import 'package:icon_customer/theme/theme.dart';

List<Map<String, dynamic>> _services(int count) => [
  for (var i = 1; i <= count; i++) {'id': i, 'name': 'Service $i'},
];

Future<void> _show(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(412, 915),
  double text = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
  await tester.pump();
}

Widget _grid(List<dynamic> issues, {ValueChanged<int>? onTap}) =>
    RepairIssueGrid(
      loading: false,
      error: null,
      issues: issues,
      onTapIssue: onTap ?? (_) {},
      onRetry: () {},
    );

void main() {
  testWidgets('the first eight services are shown, in two rows of four', (
    tester,
  ) async {
    await _show(tester, _grid(_services(11)));

    expect(find.byType(RepairIssueTile), findsNWidgets(8));
    expect(find.text('Service 8'), findsOneWidget);
    expect(find.text('Service 9'), findsNothing);
    final tops = {
      for (var i = 1; i <= 8; i++)
        tester.getTopLeft(find.text('Service $i')).dy,
    };
    expect(tops, hasLength(2));
  });

  testWidgets('"View more" opens all services, and one of them is chosen', (
    tester,
  ) async {
    final chosen = <int>[];
    await _show(tester, _grid(_services(11), onTap: chosen.add));

    await tester.tap(find.text('View more'));
    await tester.pumpAndSettle();
    expect(find.text('Services Available'), findsOneWidget);

    await tester.ensureVisible(find.text('Service 11'));
    await tester.tap(find.text('Service 11'));
    await tester.pumpAndSettle();
    expect(chosen, [11]);
    expect(find.text('Services Available'), findsNothing);
  });

  testWidgets('with eight services or fewer there is no "View more"', (
    tester,
  ) async {
    await _show(tester, _grid(_services(8)));
    expect(find.byType(RepairIssueTile), findsNWidgets(8));
    expect(find.text('View more'), findsNothing);
  });

  testWidgets('a service without a picture shows its icon', (tester) async {
    await _show(
      tester,
      _grid([
        {'id': 1, 'name': 'Battery Replacement', 'image': null},
        {'id': 2, 'name': 'Speaker Repair', 'image': ''},
      ]),
    );
    expect(find.byIcon(Icons.battery_charging_full_outlined), findsOneWidget);
    expect(find.byIcon(Icons.volume_up_outlined), findsOneWidget);
    expect(find.byType(NetImage), findsNothing);
    expect(find.text('Battery'), findsOneWidget);
  });

  testWidgets('the tiles do not touch on a very narrow phone', (tester) async {
    await _show(tester, _grid(_services(8)), size: const Size(320, 640));
    final tiles = find.byType(RepairIssueTile);
    final first = tester.getRect(tiles.at(0));
    expect(first.right, lessThan(tester.getRect(tiles.at(1)).left));
    expect(first.width, closeTo(first.height, 0.01));
  });

  testWidgets('very large text gives two in a row and cuts no name', (
    tester,
  ) async {
    await _show(
      tester,
      _grid([
        {'id': 1, 'name': 'Microphone Repair'},
        {'id': 2, 'name': 'Charging Port Repair'},
        {'id': 3, 'name': 'Battery Replacement'},
      ]),
      size: const Size(360, 640),
      text: 2,
    );
    final tiles = find.byType(RepairIssueTile);
    expect(
      tester.getTopLeft(tiles.at(2)).dy,
      greaterThan(tester.getTopLeft(tiles.at(0)).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('services that did not load can be asked for again', (
    tester,
  ) async {
    var asked = 0;
    await _show(
      tester,
      RepairIssueGrid(
        loading: false,
        error: 'no network',
        issues: const [],
        onTapIssue: (_) {},
        onRetry: () => asked++,
      ),
    );
    expect(find.text('Could not load repair types.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(asked, 1);
  });

  testWidgets('eight brands are shown, and a tap says which', (tester) async {
    final tapped = <Object?>[];
    var more = 0;
    await _show(
      tester,
      RepairTopBrandsGrid(
        brands: [
          for (var i = 1; i <= 10; i++) {'id': i, 'name': 'Brand $i'},
        ],
        onTapBrand: (brand) => tapped.add(brand['id']),
        onViewMore: () => more++,
        onRetry: () {},
      ),
    );
    expect(find.text('Brand 8'), findsOneWidget);
    expect(find.text('Brand 9'), findsNothing);
    await tester.tap(find.text('Brand 3'));
    await tester.tap(find.text('View more'));
    expect(tapped, [3]);
    expect(more, 1);
  });
}
