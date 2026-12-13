import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/design/icon_merchandising.dart';
import 'package:icon_customer/common/widgets/design/icon_navigation.dart';
import 'package:icon_customer/core/theme.dart';
import 'package:icon_customer/screens/shell/widgets/fade_indexed_stack.dart';

final _banners = [
  {'headline': 'Banner one', 'image': null},
  {'headline': 'Banner two', 'image': null},
  {'headline': 'Banner three', 'image': null},
];

/// Two tabs: a banner carousel, and a plain second page to switch to.
Future<void> _pumpShell(WidgetTester tester, {required int index}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(),
      home: Scaffold(
        body: FadeIndexedStack(
          index: index,
          children: [
            IconBannerCarousel(banners: _banners, onTap: (_) {}),
            const Text('second tab'),
            const Text('third tab'),
          ],
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  group('a tab that is not on screen stands down', () {
    testWidgets('the banner carousel stops advancing once it is offstage', (
      tester,
    ) async {
      await _pumpShell(tester, index: 0);

      // On screen and advancing.
      await tester.pump(const Duration(seconds: 6));
      expect(find.byType(IconBannerCarousel), findsOneWidget);

      // Switch away. The Store stays mounted behind the new tab — that is what
      // preserves its scroll position — but its carousel has no business
      // advancing a page nobody can see.
      await _pumpShell(tester, index: 1);
      await tester.pump(const Duration(milliseconds: 300));

      // If the autoplay timer were still armed, pumping past its interval would
      // leave a pending timer at the end of the test and the harness would fail
      // it. Settling cleanly is the assertion.
      await tester.pump(const Duration(seconds: 20));
      expect(tester.takeException(), isNull);
    });

    testWidgets('it starts again when the tab comes back', (tester) async {
      await _pumpShell(tester, index: 0);
      await _pumpShell(tester, index: 1);
      await _pumpShell(tester, index: 0);
      await tester.pump(const Duration(seconds: 6));

      // Back on screen and still working: the page controller is attached and
      // the carousel is drawing.
      expect(find.byType(IconBannerCarousel), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tab is not built until it is first opened', (tester) async {
      await _pumpShell(tester, index: 0);

      // skipOffstage: false is the whole point of these two assertions. An
      // IndexedStack keeps every child in the tree and paints one, so the
      // default finder — which ignores offstage widgets — cannot tell "never
      // built" from "built and hidden", which is exactly the difference being
      // tested.
      expect(find.text('second tab', skipOffstage: false), findsNothing);
      expect(find.text('third tab', skipOffstage: false), findsNothing);

      await _pumpShell(tester, index: 1);
      expect(find.text('second tab', skipOffstage: false), findsOneWidget);
      // Still never opened, so still not built.
      expect(find.text('third tab', skipOffstage: false), findsNothing);
    });

    testWidgets('a tab that has been opened stays alive behind the others', (
      tester,
    ) async {
      await _pumpShell(tester, index: 0);
      await _pumpShell(tester, index: 1);
      await _pumpShell(tester, index: 0);

      // Returning to a visited tab must not throw it away: keeping it mounted
      // is what preserves its scroll position and its state.
      expect(find.text('second tab', skipOffstage: false), findsOneWidget);
    });
  });

  group('the rotating search hint', () {
    testWidgets('does not cycle while its screen is offstage', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: FadeIndexedStack(
              index: 0,
              children: [
                IconSearchBar(
                  readOnly: true,
                  onTap: () {},
                  suggestions: const ['Search phones', 'Search brands'],
                ),
                const Text('elsewhere'),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Search phones'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: FadeIndexedStack(
              index: 1,
              children: [
                IconSearchBar(
                  readOnly: true,
                  onTap: () {},
                  suggestions: const ['Search phones', 'Search brands'],
                ),
                const Text('elsewhere'),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      // Past the 2.6s hold several times over. A live timer here would be a
      // rebuild every 2.6 seconds for a search bar nobody can see, and would
      // leave the test with a pending timer.
      await tester.pump(const Duration(seconds: 15));
      expect(tester.takeException(), isNull);
    });
  });
}
