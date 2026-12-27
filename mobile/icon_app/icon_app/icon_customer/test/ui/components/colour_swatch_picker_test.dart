import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/components.dart';

import '../../support/components.dart';

void main() {
  setUpAll(loadAppFonts);

  /// The middle of each circle's colour, in the order they are drawn.
  List<Color> fills(WidgetTester tester) => [
    for (final box in tester.widgetList<DecoratedBox>(
      find.descendant(
        of: find.byType(ColourSwatchPicker),
        matching: find.byType(DecoratedBox),
      ),
    ))
      if ((box.decoration as BoxDecoration).gradient case final finish?)
        finish.colors[1],
  ];

  testWidgets('an available colour is the catalogue\'s own, a sold-out one is '
      'faded and can still be tapped', (tester) async {
    int? tapped;
    await pumpComponent(
      tester,
      ColourSwatchPicker(
        colours: const [
          ProductColour(name: 'Black', hex: '#1f1f1f'),
          ProductColour(name: 'White', hex: '#f5f5f5', available: false),
          ProductColour(name: 'Red', hex: '#c0262d', available: false),
        ],
        selectedIndex: 0,
        onChanged: (i) => tapped = i,
      ),
      palette: AppPalette.midnightNavyTangerineLight,
    );
    final [black, _, red] = fills(tester);
    expect(black, AppPalette.fromHex('#1f1f1f', AppPalette.white));
    final full = AppPalette.fromHex('#c0262d', AppPalette.white);
    expect(red, isNot(full));
    expect(red.computeLuminance(), greaterThan(full.computeLuminance()));

    await tester.tap(find.text('Red'));
    expect(tapped, 2);
    expect(find.text('Out of stock'), findsNWidgets(2));
    expect(find.bySemanticsLabel('Red, out of stock'), findsOneWidget);
    expectNoOverflow(tester);
  });

  testWidgets('a colour with no value of its own is still drawn', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      ColourSwatchPicker(
        colours: const [ProductColour(name: 'Unlisted')],
        selectedIndex: -1,
        onChanged: (_) {},
      ),
    );
    expect(fills(tester), hasLength(1));
  });

  testWidgets('with a photo of any colour the row is photos', (tester) async {
    int? tapped;
    await pumpComponent(
      tester,
      ColourSwatchPicker(
        colours: const [
          ProductColour(
            name: 'Black',
            hex: '#1f1f1f',
            photo: 'https://example.test/black.png',
            cutout: true,
          ),
          ProductColour(
            name: 'White',
            hex: '#f5f5f5',
            photo: 'https://example.test/white.png',
            available: false,
          ),
          ProductColour(name: 'Red', hex: '#c0262d'),
        ],
        selectedIndex: 0,
        onChanged: (i) => tapped = i,
      ),
      palette: AppPalette.midnightNavyTangerineLight,
    );
    expect(
      [
        for (final p in tester.widgetList<TilePicture>(
          find.byType(TilePicture),
        ))
          p.url,
      ],
      ['https://example.test/black.png', 'https://example.test/white.png'],
    );
    // Red has no photo: its swatch, in a tile as large as the others.
    expect(fills(tester), isNotEmpty);
    final tiles = [
      for (final box in tester.widgetList<AnimatedContainer>(
        find.byType(AnimatedContainer),
      ))
        tester.getSize(find.byWidget(box)),
    ];
    expect(tiles, hasLength(3));
    expect(tiles.toSet(), hasLength(1));
    expect(tiles.first, AppProduct.colourPhoto);
    // The page writes the chosen name beside its heading.
    expect(find.text('Black'), findsNothing);

    await tester.tapAt(tester.getCenter(find.byType(TilePicture).last));
    expect(tapped, 1);
    // Said across the one that is out of stock, in its middle, and on no other.
    expect(
      tester.getCenter(find.text('Out of stock')).dy,
      closeTo(tester.getCenter(find.byType(TilePicture).last).dy, 1),
    );
    expect(find.bySemanticsLabel('White, out of stock'), findsOneWidget);
    expectNoOverflow(tester);
  });

  test(
    '"Out of stock" can be read over the darkest and the lightest photo',
    () {
      final colors = AppPalette.midnightNavyTangerineLight;
      for (final photo in [AppPalette.white, AppPalette.night]) {
        final shaded = Color.alphaBlend(
          colors.textPrimary.withValues(alpha: AppProduct.soldOutShade),
          photo,
        );
        final band = Color.alphaBlend(
          colors.surface.withValues(alpha: AppProduct.soldOutBand),
          shaded,
        );
        final (a, b) = (
          band.computeLuminance(),
          colors.danger.computeLuminance(),
        );
        expect((a + 0.05) / (b + 0.05), greaterThan(4.5));
      }
    },
  );

  testWidgets('the chosen photo is brought into sight, and only as far as '
      'needed', (tester) async {
    Future<double> chosen(int index) async {
      await pumpComponent(
        tester,
        ColourSwatchPicker(
          colours: [
            for (var i = 0; i < 9; i++)
              ProductColour(name: 'Colour $i', photo: 'https://x.test/$i.png'),
          ],
          selectedIndex: index,
          onChanged: (_) {},
        ),
      );
      await tester.pumpAndSettle();
      final width =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      final tile = tester.getRect(find.bySemanticsLabel('Colour $index'));
      expect(tile.left, greaterThanOrEqualTo(0));
      expect(tile.right, lessThanOrEqualTo(width));
      return tester
          .state<ScrollableState>(find.byType(Scrollable).last)
          .position
          .pixels;
    }

    expect(await chosen(0), 0);
    final far = await chosen(7);
    expect(far, greaterThan(0));
    expect(await chosen(6), far);
    expect(await chosen(0), 0);
    expectNoOverflow(tester);
  });

  test('a tile is a pale shade of its colour, and plain for black, white and '
      'silver', () {
    final colors = AppPalette.midnightNavyTangerineLight;
    for (final hex in ['#1f1f1f', '#f5f5f5', '#c9c9cc']) {
      final colour = AppPalette.fromHex(hex, AppPalette.white);
      expect(AppProduct.colourTile(colour, colors), colors.surfaceMuted);
    }
    for (final hex in ['#a7b8cf', '#aab08a', '#c0262d']) {
      final colour = AppPalette.fromHex(hex, AppPalette.white);
      final tile = HSLColor.fromColor(AppProduct.colourTile(colour, colors));
      expect(tile.lightness, closeTo(0.93, 0.01));
      expect(tile.hue, closeTo(HSLColor.fromColor(colour).hue, 8));
    }
  });
}
