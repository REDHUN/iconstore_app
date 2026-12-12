import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
      'action': {'type': 'condition', 'phone_type': 'new', 'title': 'Brand New'},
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
            isWishlisted: (_) => false,
            onWishlist: (_, _) {},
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

void main() {
  testWidgets('the three conditions are shown with their own wording', (
    tester,
  ) async {
    await _pumpSection(tester, _conditionSection(title: 'Shop by Condition'));

    expect(find.text('Shop by Condition'), findsOneWidget);
    for (final pair in const [
      ['Brand New', 'Factory sealed'],
      ['iCON Renewed', 'Quality tested & certified'],
      ['Pre-Owned', 'Budget-friendly used phones'],
    ]) {
      expect(find.text(pair[0]), findsOneWidget);
      expect(find.text(pair[1]), findsOneWidget);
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
              isWishlisted: (_) => false,
              onWishlist: (_, _) {},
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

  testWidgets('the renderer counts condition_grid as a type it can draw', (
    tester,
  ) async {
    expect(HomeSectionRenderer.supportedTypes, contains('condition_grid'));
  });
}
