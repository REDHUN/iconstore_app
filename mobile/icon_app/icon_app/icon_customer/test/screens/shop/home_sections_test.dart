import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/common.dart';
import 'package:icon_customer/screens/shop/widgets/brand_rail.dart';
import 'package:icon_customer/screens/shop/widgets/budget_phone.dart';
import 'package:icon_customer/screens/shop/widgets/budget_steps.dart';
import 'package:icon_customer/screens/shop/widgets/category_tiles.dart';
import 'package:icon_customer/screens/shop/widgets/feature_tiles.dart';
import 'package:icon_customer/screens/shop/widgets/home_heading.dart';
import 'package:icon_customer/screens/shop/widgets/home_section_renderer.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/components.dart';

import '../../support/components.dart';
import '../../support/home_layouts.dart';

const _colors = AppPalette.midnightNavyTangerineLight;

Map<String, dynamic> _section(int id) =>
    newSections().firstWhere((s) => s['id'] == id);

void main() {
  setUpAll(loadAppFonts);

  group('the whole page', () {
    for (final (width, scale) in [
      (360.0, 1.0),
      (360.0, 1.6),
      (412.0, 1.0),
      (412.0, 1.6),
    ]) {
      testWidgets('nothing overflows at $width, text $scale', (tester) async {
        await pumpHome(
          tester,
          [heroSection(), ...newSections()],
          width: width,
          height: 5200,
          textScale: scale,
        );
        expectNoOverflow(tester);
        // The last thing on the page, so all of it was built.
        expect(find.text('Market'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('nor does the page of an older server ($width, $scale)', (
        tester,
      ) async {
        await pumpHome(
          tester,
          [bannerSection(), ...oldSections()],
          width: width,
          height: 5200,
          textScale: scale,
        );
        expectNoOverflow(tester);
        expect(find.text('Free delivery'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('an older server gets the looks it always had', (tester) async {
      await pumpHome(tester, [bannerSection(), ...oldSections()], height: 5200);
      for (final type in [
        BrandRail,
        BudgetSteps,
        CategoryTileRow,
        FeatureTiles,
      ]) {
        expect(find.byType(type), findsNothing, reason: '$type');
      }
      // The names under the logos, the chips, and the four cards.
      expect(find.text('Samsung'), findsOneWidget);
      expect(find.byType(AppFilterChip), findsNWidgets(4));
      expect(find.byType(TrustRow), findsOneWidget);
      expect(
        tester
            .widgetList<ProductCard>(find.byType(ProductCard))
            .every((c) => c.tint == null),
        isTrue,
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('today’s layout keeps its looks on a newer server', (
      tester,
    ) async {
      // The colours are sent already; the page has not been published yet.
      final sections = newSections()
          .where((s) => [3, 4, 7].contains(s['id']))
          .toList();
      await pumpHome(tester, [bannerSection(), ...sections], height: 5200);
      expect(find.byType(CategoryTileRow), findsNothing);
      expect(find.byType(TrustRow), findsOneWidget);
      expect(
        tester.widgetList<ProductCard>(find.byType(ProductCard)).first.tint,
        isNull,
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a section it does not know is skipped, not the page', (
      tester,
    ) async {
      await pumpHome(tester, [
        heroSection(),
        {'id': 50, 'type': 'hologram', 'title': 'From next year'},
        serviceSection(),
      ], height: 2000);
      expect(find.text('From next year'), findsNothing);
      expect(find.text('Repair'), findsWidgets);
      expectNoOverflow(tester);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('it keeps the order the server sent', (tester) async {
      final sections = newSections().reversed.toList();
      await pumpHome(tester, [heroSection(), ...sections], height: 5200);
      final drawn = tester
          .widgetList<HomeSectionRenderer>(find.byType(HomeSectionRenderer))
          .map((r) => r.section.id);
      expect(drawn, sections.map((s) => s['id']));
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('Shop by Brand', () {
    testWidgets('names are for the screen reader only', (tester) async {
      final handle = tester.ensureSemantics();
      final opened = await pumpSection(tester, _section(2));
      expect(find.text('Samsung'), findsNothing);
      expect(find.bySemanticsLabel('Samsung'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Samsung'));
      expect(opened.single.targetId, 2);
      handle.dispose();
    });

    testWidgets('a logo fills its circle, under the ring, in both rows', (
      tester,
    ) async {
      for (final style in ['rail', 'grid']) {
        await pumpSection(tester, {
          'id': 2,
          'type': 'brand_grid',
          'title': 'Shop by Brand',
          'config': {'display_style': style},
          'items': [
            {'id': 1, 'title': 'Apple', 'logo': 'https://example.test/a.png'},
          ],
        });
        final circle = find.byWidgetPredicate(
          (w) => w is Container && w.foregroundDecoration != null,
        );
        final logo = find.byWidgetPredicate(
          (w) => w is TilePicture || w is NetImage,
        );
        expect(tester.getSize(circle), const Size.square(AppHome.brand));
        expect(tester.getSize(logo).height, AppHome.brandLogo);
        expect(tester.getCenter(logo), tester.getCenter(circle));
        // The file's white corners reach past the circle.
        expect(tester.widget<Container>(circle).clipBehavior, isNot(Clip.none));
      }
    });

    testWidgets('the ring is there only while a finger is', (tester) async {
      await pumpSection(tester, _section(2));
      Color ring(int i) {
        final circle = tester.widgetList<Container>(
          find.descendant(
            of: find.byType(BrandRail),
            matching: find.byWidgetPredicate(
              (w) => w is Container && w.foregroundDecoration != null,
            ),
          ),
        );
        final d = circle.elementAt(i).foregroundDecoration! as BoxDecoration;
        return (d.border! as Border).top.color;
      }

      for (var i = 0; i < 3; i++) {
        expect(ring(i), isNot(_colors.accentSoft));
      }
      final finger = await tester.startGesture(
        tester.getCenter(find.byType(AppPressable).at(2)),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        [for (var i = 0; i < 3; i++) ring(i) == _colors.accentSoft],
        [false, true, false],
      );
      await finger.up();
      await tester.pump(const Duration(milliseconds: 200));
      expect(ring(1), isNot(_colors.accentSoft));
    });
  });

  group('Shop by Budget', () {
    Finder steps() => find.descendant(
      of: find.byType(BudgetSteps),
      matching: find.byType(AppPressable),
    );

    testWidgets('four steps with a phone on each, higher and higher', (
      tester,
    ) async {
      final opened = await pumpSection(tester, _section(5));
      const phone = 104;
      expect(
        [for (var i = 0; i < 4; i++) tester.getSize(steps().at(i)).height],
        [phone + 72, phone + 96, phone + 120, phone + 144],
      );
      // One floor, and no gaps: each step begins where the last one ends.
      final rects = [for (var i = 0; i < 4; i++) tester.getRect(steps().at(i))];
      expect({for (final r in rects) r.bottom}, hasLength(1));
      for (var i = 1; i < 4; i++) {
        expect(rects[i].left, moreOrLessEquals(rects[i - 1].right));
      }
      final phones = tester.widgetList<BudgetPhone>(find.byType(BudgetPhone));
      expect([for (final p in phones) p.cameras], [1, 2, 2, 3]);
      await tester.tap(steps().at(1));
      expect(opened.single.maxPrice, 20000);
      expect(opened.single.title, '₹10k to ₹20k', reason: 'heads the list');
    });

    testWidgets('the heading is inside the panel, clear of the phones', (
      tester,
    ) async {
      for (final (width, scale) in [
        (412.0, 1.0),
        (360.0, 1.0),
        (412.0, 1.6),
        (360.0, 1.6),
        (360.0, 2.0),
      ]) {
        await pumpSection(
          tester,
          {..._section(5), 'subtitle': 'Tap a price'},
          width: width,
          textScale: scale,
        );
        final panel = tester.getRect(find.byType(ClipRRect).first);
        final words = [
          tester.getRect(find.text('Shop by Budget')),
          tester.getRect(find.text('Tap a price')),
        ];
        for (final r in words) {
          expect(panel.contains(r.topLeft), isTrue, reason: '$width $scale');
        }
        // The words themselves, not the empty rest of their line.
        for (final phone in find.byType(BudgetPhone).evaluate()) {
          final box = phone.renderObject! as RenderBox;
          final rect = box.localToGlobal(Offset.zero) & box.size;
          for (final r in words) {
            expect(rect.overlaps(r), isFalse, reason: '$width $scale');
          }
        }
        expectNoOverflow(tester);
      }
      // The size in the drawing.
      await pumpSection(tester, {..._section(5), 'subtitle': 'Tap a price'});
      expect(
        tester.getSize(find.byType(ClipRRect).first),
        const Size(372, 288),
      );
    });

    testWidgets('a step is read as one button with its range', (tester) async {
      await pumpSection(tester, _section(5));
      expect(find.bySemanticsLabel('Under ₹10k'), findsOneWidget);
      expect(find.bySemanticsLabel('Above ₹35k'), findsOneWidget);
    });

    testWidgets('"View all" in the panel can be pressed', (tester) async {
      final opened = await pumpSection(tester, {
        ..._section(5),
        'config': {'display_style': 'steps', 'show_view_all': true},
        'action': {'type': 'products'},
      });
      await tester.tap(find.byType(HeadingLink));
      expect(opened.single.type, 'products');
    });

    testWidgets('no heading, no room kept for one', (tester) async {
      await pumpSection(tester, {
        ..._section(5),
        'config': {'display_style': 'steps', 'show_header': false},
      }, width: 360);
      expect(find.text('Shop by Budget'), findsNothing);
      expect(tester.getSize(find.byType(ClipRRect).first).height, 288);
    });

    testWidgets('large amounts are never cut short', (tester) async {
      await pumpSection(tester, _section(5), width: 360, textScale: 1.6);
      for (final amount in ['₹10k', '₹20k']) {
        final paragraph = tester.renderObject<RenderBox>(find.text(amount));
        expect(paragraph.size.height, greaterThanOrEqualTo(24 * 1.6 - 1));
      }
      expectNoOverflow(tester);
    });

    testWidgets('too many to climb is a row of chips', (tester) async {
      final section = _section(5);
      final items = section['items'] as List;
      await pumpSection(tester, {
        ...section,
        'items': [...items, ...items],
      });
      expect(find.byType(BudgetSteps), findsNothing);
      expect(find.byType(AppFilterChip), findsWidgets);
    });
  });

  group('picture tiles', () {
    testWidgets('one tall and two short that end level', (tester) async {
      await pumpSection(tester, _section(6));
      Size size(String title) => tester.getSize(
        find.ancestor(
          of: find.text(title),
          matching: find.byType(HomeTilePress),
        ),
      );
      expect(size('Camera').height, 260);
      expect(size('Battery').height, 124);
      expect(size('Gaming').height, 124);
    });

    testWidgets('a tile that opens nothing is not a button', (tester) async {
      final handle = tester.ensureSemantics();
      final opened = await pumpSection(tester, _section(6));
      expect(
        tester.getSemantics(find.bySemanticsLabel(RegExp('^Camera'))),
        isNot(isSemantics(isButton: true)),
      );
      await tester.tap(find.bySemanticsLabel(RegExp('^Camera')));
      expect(opened, isEmpty);
      await tester.tap(find.bySemanticsLabel(RegExp('^Battery')));
      expect(opened, hasLength(1));
      handle.dispose();
    });

    testWidgets('category tiles are 238 and 166 high', (tester) async {
      await pumpSection(tester, _section(4));
      final rows = find.byType(CategoryTileRow);
      expect(tester.getSize(rows.at(0)).height, 238);
      expect(tester.getSize(rows.at(1)).height, 166);
    });
  });

  group('Just Landed', () {
    testWidgets('a cut-out stands on the colour, a photo on a white card', (
      tester,
    ) async {
      await pumpSection(tester, _section(3));
      Finder card(int i) => find.descendant(
        of: find.byType(ProductCard).at(i),
        matching: find.byKey(const ValueKey('photo card')),
      );
      expect(card(0), findsNothing);
      expect(card(1), findsOneWidget);
    });

    testWidgets('a brand with no tint gets the plain panel and no light', (
      tester,
    ) async {
      await pumpSection(tester, _section(3));
      final glow = tester.widget<SoftGlow>(
        find.descendant(
          of: find.byType(ProductCard).at(1),
          matching: find.byType(SoftGlow),
        ),
      );
      expect(glow.light, isNull);
      expect(
        find.descendant(
          of: find.byType(ProductCard).at(1),
          matching: find.byWidgetPredicate(
            (w) => w is ColoredBox && w.color == _colors.surfaceMuted,
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('it says only what the server sent', (tester) async {
      await pumpSection(tester, _section(3), width: 800);
      expect(find.text('Midnight'), findsOneWidget);
      expect(find.text('4 colours'), findsOneWidget);
      expect(find.text('Sold out'), findsOneWidget);
      expect(find.text('Notify me'), findsOneWidget);
    });

    testWidgets('prices share a line, and the card is as tall as it says', (
      tester,
    ) async {
      for (final scale in [1.0, 1.3, 1.6]) {
        await pumpSection(tester, _section(3), width: 360, textScale: scale);
        expectNoOverflow(tester);
        final prices = find.byType(PriceBlock);
        expect(
          tester.getTopLeft(prices.at(0)).dy,
          tester.getTopLeft(prices.at(1)).dy,
        );
        final panel = tester.getSize(
          find
              .descendant(
                of: find.byType(ProductCard).first,
                matching: find.byType(SoftGlow),
              )
              .first,
        );
        expect(panel.width / panel.height, closeTo(AppHome.panelAspect, 0.01));
      }
    });
  });

  testWidgets('a price is never cut short on a home card', (tester) async {
    final shelf = _section(3);
    await pumpSection(
      tester,
      {
        ...shelf,
        'products': [
          {
            ...productPayload(price: 129999, newPrice: 159900),
            'card_tint': null,
          },
          {
            ...productPayload(id: 2, price: 129999, variantCount: 3),
            'card_tint': null,
          },
        ],
      },
      width: 360,
      textScale: 1.6,
    );
    for (final price in tester.renderObjectList<RenderParagraph>(
      find.descendant(
        of: find.byType(PriceBlock),
        matching: find.byType(RichText),
      ),
    )) {
      expect(price.didExceedMaxLines, isFalse);
      expect(
        price.size.width,
        greaterThanOrEqualTo(price.getMaxIntrinsicWidth(double.infinity) - 0.5),
      );
    }
    expectNoOverflow(tester);
  });

  testWidgets('the trust strip is columns on the sheet, cards elsewhere', (
    tester,
  ) async {
    await pumpSection(tester, _section(7));
    expect(find.byType(TrustRow), findsNothing);
    expect(find.byType(AppIcon), findsNWidgets(4));
    await pumpSection(tester, _section(7), onSheet: null);
    expect(find.byType(TrustRow), findsOneWidget);
  });
}
