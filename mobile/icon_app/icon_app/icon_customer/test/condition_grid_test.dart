import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/state/wishlist_controller.dart';
import 'package:icon_customer/common/widgets/design/icon_primitives.dart';
import 'package:icon_customer/core/theme.dart';
import 'package:icon_customer/screens/shop/models/home_layout_model.dart';
import 'package:icon_customer/screens/shop/widgets/condition_grid_section.dart';
import 'package:icon_customer/screens/shop/widgets/home_section_renderer.dart';

/// A `condition_grid` section exactly as `home_serializer` builds it: three
/// tiles from `phone_type`, each carrying its own `condition` action.
Map<String, dynamic> _conditionSection({String? title}) => {
  'id': 71,
  'type': 'condition_grid',
  'sequence': 10,
  'title': ?title,
  'config': {'columns': 3, 'aspect_ratio': 1.1, 'show_header': true},
  'items': [
    {
      'id': 'new',
      'phone_type': 'new',
      'title': 'Brand New',
      'subtitle': 'Factory sealed',
      'bg_color': '#EEF4FF',
      'count': 4,
      'action': {
        'type': 'condition',
        'phone_type': 'new',
        'title': 'Brand New',
      },
    },
    {
      'id': 'refurbished',
      'phone_type': 'refurbished',
      'title': 'iCON Renewed',
      'subtitle': 'Quality tested & certified',
      'bg_color': '#EAF7F0',
      'count': 11,
      'action': {
        'type': 'condition',
        'phone_type': 'refurbished',
        'title': 'iCON Renewed',
      },
    },
    {
      'id': 'used',
      'phone_type': 'used',
      'title': 'Pre-Owned',
      'subtitle': 'Budget-friendly used phones',
      'bg_color': '#FFF4E8',
      'count': 2,
      'action': {
        'type': 'condition',
        'phone_type': 'used',
        'title': 'Pre-Owned',
      },
    },
  ],
};

Future<NavActionModel?> _pumpSection(
  WidgetTester tester,
  Map<String, dynamic> json,
) async {
  NavActionModel? tapped;
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(),
      home: Scaffold(
        body: SingleChildScrollView(
          child: HomeSectionRenderer(
            section: HomeSectionModel.fromJson(json),
            serverClockOffset: Duration.zero,
            recentlyViewed: const [],
            wishlist: _wishlist,
            onProductTap: (_, _) {},
            onAction: (a) => tapped = a,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return tapped;
}

Future<void> _pumpAt(
  WidgetTester tester,
  Map<String, dynamic> json, {
  required double width,
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = Size(width * 3, 900 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(),
      home: MediaQuery(
        data: MediaQueryData.fromView(
          tester.view,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: SingleChildScrollView(
            child: HomeSectionRenderer(
              section: HomeSectionModel.fromJson(json),
              serverClockOffset: Duration.zero,
              recentlyViewed: const [],
              wishlist: _wishlist,
              onProductTap: (_, _) {},
              onAction: (_) {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// How many distinct rows the three tiles are laid out on.
int _rowCount(WidgetTester tester) {
  final tops = <double>{};
  for (final label in const ['Brand New', 'iCON Renewed', 'Pre-Owned']) {
    tops.add(tester.getRect(find.text(label)).top.roundToDouble());
  }
  return tops.length;
}

/// The renderer needs somewhere to read wishlist state from; these cases
/// never change it.
final _wishlist = WishlistController();

void main() {
  testWidgets('the three conditions are shown with their own wording', (
    tester,
  ) async {
    await _pumpSection(tester, _conditionSection(title: 'Shop by Condition'));

    expect(find.text('Shop by Condition'), findsOneWidget);
    for (final label in const ['Brand New', 'iCON Renewed', 'Pre-Owned']) {
      expect(find.text(label), findsOneWidget);
    }

    // The server still sends a subtitle per tile; the tile does not draw it.
    // Three tiles across a phone have room for a label, not a sentence each.
    for (final blurb in const [
      'Factory sealed',
      'Quality tested & certified',
      'Budget-friendly used phones',
    ]) {
      expect(find.text(blurb, skipOffstage: false), findsNothing);
    }
  });

  testWidgets('a tile opens that condition rather than the whole shop', (
    tester,
  ) async {
    NavActionModel? tapped;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: HomeSectionRenderer(
              section: HomeSectionModel.fromJson(
                _conditionSection(title: 'Shop by Condition'),
              ),
              serverClockOffset: Duration.zero,
              recentlyViewed: const [],
              wishlist: _wishlist,
              onProductTap: (_, _) {},
              onAction: (a) => tapped = a,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('iCON Renewed'));
    await tester.pump();

    expect(tapped?.type, 'condition');
    expect(tapped?.phoneType, 'refurbished');
    expect(tapped?.title, 'iCON Renewed');
  });

  testWidgets('an untitled section still names itself', (tester) async {
    // The heading is the one piece of copy the admin can leave blank, and a
    // row of three bare tiles reads as though something failed to load.
    await _pumpSection(tester, _conditionSection());

    expect(find.text(ConditionGridSection.defaultTitle), findsOneWidget);
  });

  testWidgets('no tiles means no section, not an empty heading', (
    tester,
  ) async {
    final json = _conditionSection(title: 'Shop by Condition');
    json['items'] = <Map<String, dynamic>>[];
    await _pumpSection(tester, json);

    expect(find.text('Shop by Condition'), findsNothing);
  });

  testWidgets('each tile says how many phones are behind it', (tester) async {
    await _pumpSection(tester, _conditionSection(title: 'Shop by Condition'));

    expect(find.text('4 phones'), findsOneWidget);
    expect(find.text('11 phones'), findsOneWidget);
    expect(find.text('2 phones'), findsOneWidget);
  });

  testWidgets('an empty condition says so instead of showing "0 phones"', (
    tester,
  ) async {
    final json = _conditionSection(title: 'Shop by Condition');
    (json['items'] as List)[0]['count'] = 0;
    await _pumpSection(tester, json);

    expect(find.text('Coming soon'), findsOneWidget);
    expect(find.text('0 phones'), findsNothing);
  });

  testWidgets('the tiles hold on a small phone with scaled-up text', (
    tester,
  ) async {
    // The admin's aspect ratio is a floor, not the height: a wide ratio or a
    // large text setting must grow the tiles rather than clip their subtitle.
    tester.view.physicalSize = const Size(320 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final json = _conditionSection(title: 'Shop by Condition');
    (json['config'] as Map)['aspect_ratio'] = 2.0;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: MediaQuery(
          data: MediaQueryData.fromView(
            tester.view,
          ).copyWith(textScaler: const TextScaler.linear(1.6)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: HomeSectionRenderer(
                section: HomeSectionModel.fromJson(json),
                serverClockOffset: Duration.zero,
                recentlyViewed: const [],
                wishlist: _wishlist,
                onProductTap: (_, _) {},
                onAction: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('the renderer counts condition_grid as a type it can draw', (
    tester,
  ) async {
    expect(HomeSectionRenderer.supportedTypes, contains('condition_grid'));
  });

  group('the row breaks before it clips a title', () {
    testWidgets('three across on a normal phone', (tester) async {
      await _pumpAt(
        tester,
        _conditionSection(title: 'Shop by Condition'),
        width: 390,
      );
      expect(_rowCount(tester), 1, reason: 'the design is three across');
    });

    testWidgets('still three across on a 360dp phone', (tester) async {
      // The common Android width. Three across is the design and it holds
      // here, which is what the threshold is tuned to.
      await _pumpAt(
        tester,
        _conditionSection(title: 'Shop by Condition'),
        width: 360,
      );
      expect(_rowCount(tester), 1);
    });

    testWidgets('two columns on a 320dp phone', (tester) async {
      // The glyph shares the title's line, so a third of a 320dp row is no
      // longer enough for the title beside it. Two roomy tiles and an orphan
      // beat three that cut the name of the store's own programme.
      await _pumpAt(
        tester,
        _conditionSection(title: 'Shop by Condition'),
        width: 320,
      );
      expect(_rowCount(tester), greaterThan(1));
    });

    testWidgets('two columns once the text is scaled up', (tester) async {
      // At 1.5x there is not room for three, and three cramped tiles that clip
      // their subtitles are worse than two roomy ones and an orphan.
      await _pumpAt(
        tester,
        _conditionSection(title: 'Shop by Condition'),
        width: 390,
        textScale: 1.5,
      );
      expect(_rowCount(tester), greaterThan(1));
    });

    testWidgets('the break keeps the order the server sent', (tester) async {
      await _pumpAt(
        tester,
        _conditionSection(title: 'Shop by Condition'),
        width: 360,
        textScale: 1.5,
      );
      final tops = [
        for (final label in const ['Brand New', 'iCON Renewed', 'Pre-Owned'])
          tester.getRect(find.text(label)).top,
      ];
      // Reading order is preserved: nothing above something that came before
      // it in the payload.
      expect(tops[0], lessThanOrEqualTo(tops[1]));
      expect(tops[1], lessThanOrEqualTo(tops[2]));
    });

    testWidgets('no tile is singled out: all three share one card colour', (
      tester,
    ) async {
      await _pumpAt(
        tester,
        _conditionSection(title: 'Shop by Condition'),
        width: 390,
      );

      final colours = tester
          .widgetList<Container>(
            find.descendant(
              of: find.byType(ConditionGridSection),
              matching: find.byType(Container),
            ),
          )
          .map((c) => c.decoration)
          .whereType<BoxDecoration>()
          .where((d) => d.borderRadius == BorderRadius.circular(IconRadius.xl))
          .map((d) => d.color)
          .toList();

      expect(colours, hasLength(3));
      expect(colours.toSet(), hasLength(1));
    });

    testWidgets('the three footers sit on one line', (tester) async {
      await _pumpAt(
        tester,
        _conditionSection(title: 'Shop by Condition'),
        width: 390,
      );

      // A one-line title must not lift its tile's count above a two-line
      // title's: the text block below the glyph is a fixed height.
      final tops = [
        tester.getTopLeft(find.text('4 phones')).dy,
        tester.getTopLeft(find.text('11 phones')).dy,
        tester.getTopLeft(find.text('2 phones')).dy,
      ];
      expect(tops[1], closeTo(tops[0], 0.5));
      expect(tops[2], closeTo(tops[0], 0.5));
    });

    testWidgets('a tile is as tall as what is in it', (tester) async {
      await _pumpAt(
        tester,
        _conditionSection(title: 'Shop by Condition'),
        width: 390,
      );

      final tile = find
          .ancestor(
            of: find.text('Brand New'),
            matching: find.byType(IconPressable),
          )
          .first;
      final height = tester.getSize(tile).height;
      // 1dp of border and 11dp of padding top and bottom, the two lines
      // reserved for the name, 8dp, and the count. The section used to size its tiles from the
      // admin's aspect ratio, which padded the bottom of every one of them
      // with dead space once the tile became a label rather than a card.
      final content =
          (11 + 1) * 2 +
          tester.getSize(find.text('Brand New')).height +
          8 +
          tester
              .getSize(
                find
                    .ancestor(
                      of: find.text('2 phones'),
                      matching: find.byType(Row),
                    )
                    .first,
              )
              .height;

      expect(height, closeTo(content, 1.0));
    });

    testWidgets('no overflow on the smallest phone at the largest text', (
      tester,
    ) async {
      await _pumpAt(
        tester,
        _conditionSection(title: 'Shop by Condition'),
        width: 320,
        textScale: 2.0,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
