import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/components.dart';

import '../../support/components.dart';

const _services = [
  FolderTab(label: 'Store', glyph: AppGlyph.store),
  FolderTab(label: 'Marketplace', glyph: AppGlyph.tag),
  FolderTab(label: 'Repair', glyph: AppGlyph.repair),
];

const _navy = AppPalette.midnightNavyTangerineLight;

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required double width,
  required double textScale,
}) => pumpComponent(
  tester,
  InverseColors(ground: _navy.surfaceInverse, child: child),
  width: width,
  textScale: textScale,
  palette: _navy,
  padding: EdgeInsets.zero,
);

/// How far apart two colours are in strength; 4.5 is needed for small words.
double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance() + 0.05, b.computeLuminance() + 0.05);
  return x > y ? x / y : y / x;
}

void main() {
  setUpAll(loadAppFonts);

  test('everything on the blue panel can be read', () {
    final ink = _navy.onHeaderGround();
    for (final blue in AppMasthead.panel(_navy)!.colors) {
      expect(_contrast(ink.textPrimary, blue), greaterThan(4.5));
      expect(_contrast(ink.textSecondary, blue), greaterThan(4.5));
      expect(_contrast(AppMasthead.openIcon(ink), blue), greaterThan(3));
    }
    expect(
      _contrast(ink.textSecondary, AppMasthead.behindTabs(_navy)),
      greaterThan(4.5),
    );
  });

  test('a palette with white chrome has no blue panel', () {
    expect(AppMasthead.panel(AppPalette.onyxSilverLight), isNull);
  });

  for (final width in [360.0, 412.0]) {
    for (final scale in [1.0, 1.6, 2.0]) {
      testWidgets('folder tabs fit $width wide at ${scale}x text', (
        tester,
      ) async {
        var chosen = -1;
        await _pump(
          tester,
          FolderTabs(
            tabs: _services,
            selectedIndex: 0,
            onChanged: (i) => chosen = i,
            child: const SizedBox(height: 184),
          ),
          width: width,
          textScale: scale,
        );
        expectNoOverflow(tester);
        for (final (i, tab) in _services.indexed) {
          await tester.tap(find.text(tab.label));
          expect(chosen, i);
          // Inside its own third, so no word runs under its neighbour.
          final third = (width - AppSpacing.page * 2) / 3;
          final box = tester.getRect(find.text(tab.label));
          expect(box.left, greaterThanOrEqualTo(AppSpacing.page + third * i));
          expect(
            box.right,
            lessThanOrEqualTo(AppSpacing.page + third * (i + 1)),
          );
        }
      });

      testWidgets('underline tabs fit $width wide at ${scale}x text', (
        tester,
      ) async {
        var chosen = -1;
        await _pump(
          tester,
          UnderlineTabs(
            labels: const ['Brand New', 'iCON Renewed'],
            selectedIndex: 0,
            onChanged: (i) => chosen = i,
          ),
          width: width,
          textScale: scale,
        );
        expectNoOverflow(tester);
        await tester.tap(find.text('iCON Renewed'));
        expect(chosen, 1);
        expect(
          tester.getRect(find.text('iCON Renewed')).right,
          lessThanOrEqualTo(width - AppSpacing.page),
        );
      });
    }
  }

  testWidgets('a folder tab takes a tap on a full 48', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(
      tester,
      FolderTabs(
        tabs: _services,
        selectedIndex: 1,
        onChanged: (_) {},
        child: const SizedBox(height: 184),
      ),
      width: 412,
      textScale: 1,
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    expect(
      tester.getSemantics(find.bySemanticsLabel('Marketplace')),
      isSemantics(isButton: true, isSelected: true, hasTapAction: true),
    );
    semantics.dispose();
  });

  test('at 412 the folder is the approved drawing, for each tab', () {
    for (final (index, shift) in [(0, 0.0), (1, 124.0), (2, 248.0)]) {
      final path = AppMasthead.folder(
        const Size(412, 230),
        index: index.toDouble(),
        count: 3,
        gutter: AppSpacing.page,
        tabHeight: AppMasthead.tabHeight,
      );
      // Inside the tab's flat top, and just outside either side of it.
      expect(path.contains(Offset(82 + shift, 1)), isTrue);
      expect(path.contains(Offset(18 + shift, 20)), isFalse);
      expect(path.contains(Offset(146 + shift, 20)), isFalse);
      // The foot, the panel, and the rounded bottom corner.
      expect(path.contains(Offset(145.5 + shift, 44)), isTrue);
      expect(path.contains(const Offset(2, 100)), isTrue);
      expect(path.contains(const Offset(2, 228)), isFalse);
      expect(path.getBounds(), const Rect.fromLTWH(0, 0, 412, 230));
    }
  });
}
