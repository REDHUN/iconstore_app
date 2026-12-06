import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/animations/animated_empty_state.dart';
import 'package:icon_customer/common/widgets/common.dart';
import 'package:icon_customer/common/widgets/design/icon_primitives.dart';
import 'package:icon_customer/common/widgets/request_widgets.dart';
import 'package:icon_customer/common/widgets/shimmer.dart';
import 'package:icon_customer/core/api.dart';
import 'package:icon_customer/core/theme.dart';

/// Tests for the list body behind Orders, Repairs and Sell requests.
///
/// These three screens share one widget, and that widget used to short-circuit
/// the design system: its empty case was a bare centred string, and its error
/// case printed the exception. The claims worth holding onto are therefore
/// about *which state is shown*, not about pixels:
///
///   * filling shows a skeleton, never a blank page;
///   * empty shows the illustration and says what will appear there;
///   * a dropped connection and a server failure say different things, because
///     only the first is something the user can fix.

final _records = [
  {
    'id': 1,
    'name': 'SO0001',
    'device': 'iPhone 12 Pro Max 256GB Pacific Blue',
    'image': null,
    'state': 'paid',
    'state_label': 'Paid',
    'item_count': 2,
    'amount_total': 48999,
  },
  {
    'id': 2,
    'name': 'SO0002',
    'device': 'Redmi 9',
    'image': null,
    // Unmatched on purpose: this is the quiet default status.
    'state': 'draft',
    'state_label': 'Draft',
    'item_count': 1,
    'amount_total': 6499,
  },
];

Future<void> _pump(
  WidgetTester tester, {
  bool loading = false,
  Object? error,
  List<dynamic> items = const [],
  EmptyStateKind emptyKind = EmptyStateKind.orders,
  String? emptyTitle,
  Size size = const Size(390, 844),
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(),
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
          padding: const EdgeInsets.only(top: 47, bottom: 34),
        ),
        child: Scaffold(
          body: RequestRecordListView(
            loading: loading,
            error: error,
            items: items,
            emptyKind: emptyKind,
            emptyTitle: emptyTitle,
            onRefresh: () async {},
            subtitleBuilder: (r) => '${r['name']} · ${r['item_count']} item(s)',
            amountBuilder: (r) => (r['amount_total'] as num?) ?? 0,
            onTapItem: (_) async {},
          ),
        ),
      ),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  group('the record list shows the right state', () {
    testWidgets('filling shows a skeleton, not a blank page', (tester) async {
      await _pump(tester, loading: true);
      expect(find.byType(Shimmer), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('empty shows the illustration and the copy', (tester) async {
      await _pump(tester);
      // The asset was sitting unused in the bundle while this screen showed a
      // bare centred string.
      expect(find.byType(SvgPicture), findsWidgets);
      expect(find.text('No orders yet'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an empty title can be overridden per screen', (tester) async {
      await _pump(tester, emptyTitle: 'No repairs yet');
      expect(find.text('No repairs yet'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('offline and server failures read differently', (
      tester,
    ) async {
      await _pump(
        tester,
        error: ApiException('Failed host lookup', code: 'network'),
      );
      expect(find.text('You are offline'), findsOneWidget);
      // The transport failing is not news; the exception text is dropped.
      expect(find.textContaining('Failed host lookup'), findsNothing);

      await _pump(tester, error: ApiException('Internal error', status: 500));
      expect(find.text('Something went wrong'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('records render as cards with price and status', (
      tester,
    ) async {
      await _pump(tester, items: _records);
      expect(find.byType(RequestRecordTile), findsNWidgets(2));
      expect(find.byType(IconCard), findsNWidgets(2));
      // No Material AppBar or ListTile left in this list body.
      expect(find.byType(ListTile), findsNothing);
      expect(find.byType(StatusChip), findsNWidgets(2));
      expect(find.text('Paid'), findsOneWidget);
      expect(find.text('Draft'), findsOneWidget);
      expect(find.textContaining('48,999'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a record kept over items while refreshing', (tester) async {
      // A pull-to-refresh sets `loading` with the old rows still in hand. The
      // rows must stay: swapping them for a skeleton makes the list flash.
      await _pump(tester, loading: true, items: _records);
      expect(find.byType(RequestRecordTile), findsNWidgets(2));
      expect(find.byType(Shimmer), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('the record list holds its layout', () {
    for (final entry in {
      'small phone': const Size(320, 640),
      'phone': const Size(390, 844),
      'tablet': const Size(834, 1112),
    }.entries) {
      testWidgets('on a ${entry.key}', (tester) async {
        await _pump(tester, items: _records, size: entry.value);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('with text scaled to 1.6 on a small phone', (tester) async {
      await _pump(
        tester,
        items: _records,
        size: const Size(320, 640),
        textScale: 1.6,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('empty, with text scaled to 1.6', (tester) async {
      await _pump(tester, size: const Size(320, 640), textScale: 1.6);
      expect(tester.takeException(), isNull);
    });
  });
}
