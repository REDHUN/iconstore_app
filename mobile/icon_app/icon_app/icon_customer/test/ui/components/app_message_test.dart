import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/common.dart';
import 'package:icon_customer/core/api.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/components.dart';

import '../../support/components.dart';

/// The small messages at the foot of the page.
void main() {
  setUpAll(loadAppFonts);

  const removed = 'Apple iPhone 14 (Black, 128 GB) removed';
  late GlobalKey<ScaffoldMessengerState> key;
  late List<String> done;
  setUp(() => done = []);

  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(412, 915),
    double text = 1,
    double keyboard = 0,
    Widget? bar,
    AppColors? theme,
    FakeAccessibilityFeatures? phone,
  }) async {
    key = GlobalKey();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
    tester.platformDispatcher.textScaleFactorTestValue = text;
    if (phone != null) {
      tester.platformDispatcher.accessibilityFeaturesTestValue = phone;
    }
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      MaterialApp(
        scaffoldMessengerKey: key,
        theme: theme == null ? buildAppTheme() : buildAppTheme(theme),
        home: Scaffold(
          bottomNavigationBar: bar,
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => done.add('page'),
          ),
        ),
      ),
    );
  }

  /// Coming in takes a quarter of a second, and so does going.
  const coming = Duration(milliseconds: 251);

  Future<void> comeIn(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(coming);
  }

  /// The one that is there goes, and the next comes in.
  Future<void> change(WidgetTester tester) async {
    await comeIn(tester);
    await comeIn(tester);
  }

  Future<void> leave(WidgetTester tester) async {
    await comeIn(tester);
    await tester.pump();
  }

  void undo([String text = removed]) => showAppMessage(
    key.currentState!,
    kind: MessageKind.removed,
    text: text,
    onUndo: () => done.add('undo $text'),
  );

  void news([String text = 'It is on its way.', String title = 'Shipped']) =>
      showAppMessage(
        key.currentState!,
        kind: MessageKind.news,
        icon: AppGlyph.truck,
        title: title,
        text: text,
        onView: () => done.add('view $text'),
      );

  void say(MessageKind kind, String text) =>
      showAppMessage(key.currentState!, kind: kind, text: text);

  final words = find.textContaining('removed');
  Finder card() =>
      find.descendant(of: find.byType(SnackBar), matching: find.byType(Stack));

  Color tileOf(WidgetTester tester) {
    final tile = tester.widget<Container>(
      find
          .ancestor(of: find.byType(AppIcon), matching: find.byType(Container))
          .first,
    );
    return (tile.decoration! as BoxDecoration).color!;
  }

  group('the kinds', () {
    for (final (kind, glyph, colour) in [
      (MessageKind.done, AppGlyph.check, AppPalette.green),
      (MessageKind.problem, AppGlyph.alert, AppPalette.red),
      (MessageKind.removed, AppGlyph.trash, AppPalette.headerMark),
      (MessageKind.note, AppGlyph.info, AppPalette.headerMark),
      (MessageKind.news, AppGlyph.bell, AppPalette.headerMark),
    ]) {
      testWidgets('$kind has its icon and its colour', (tester) async {
        await pump(tester);
        say(kind, 'Words');
        await comeIn(tester);
        expect(tester.widget<AppIcon>(find.byType(AppIcon)).glyph, glyph);
        expect(tileOf(tester), colour);
      });
    }

    testWidgets('showMessage is done or a problem, and a toast is done', (
      tester,
    ) async {
      await pump(tester);
      final context = tester.element(find.byType(Scaffold));
      AppGlyph icon() => tester.widget<AppIcon>(find.byType(AppIcon)).glyph;
      showMessage(context, 'Profile saved', success: true);
      await tester.pumpAndSettle();
      expect(icon(), AppGlyph.check);
      showMessage(context, ApiException('No such phone'));
      await tester.pumpAndSettle();
      expect(icon(), AppGlyph.alert);
      expect(find.text('No such phone'), findsOneWidget);
      showAppToast(context, 'Copied "iPhone 14"');
      await tester.pumpAndSettle();
      expect(icon(), AppGlyph.check);
    });
  });

  group('the card', () {
    testWidgets('has the size of the drawing', (tester) async {
      await pump(tester);
      say(MessageKind.done, 'Profile saved');
      await comeIn(tester);
      expect(
        tester.getRect(card()),
        const Rect.fromLTWH(12, 915 - 12 - 68, 388, 68),
      );
      undo('Short');
      await change(tester);
      expect(tester.getSize(card()), const Size(388, 80));
      final button = find.byType(AppPressable);
      expect(tester.getSize(button).height, 44);
      expect(tester.getSize(button).width, greaterThanOrEqualTo(64));
      expect(tester.getRect(button).right, 412 - 24);
      final line = tester.getRect(find.byType(MessageTimeLine));
      expect(line.left, 12 + 14);
      expect(line.right, 412 - 12 - 14);
      expect(line.bottom, 915 - 12 - 9);
      expect(line.height, 4);
    });

    testWidgets('rises 20 and fades in, and is just there without animations', (
      tester,
    ) async {
      await pump(tester);
      say(MessageKind.done, 'Profile saved');
      await tester.pump();
      expect(tester.getRect(card()).bottom, 915 - 12 + 20);
      await tester.pump(coming);
      expect(tester.getRect(card()).bottom, 915 - 12);

      await pump(
        tester,
        phone: const FakeAccessibilityFeatures(disableAnimations: true),
      );
      say(MessageKind.done, 'Profile saved');
      await tester.pump();
      expect(tester.getRect(card()).bottom, 915 - 12);
    });

    testWidgets('is 480 wide at most, and the page can be tapped beside it', (
      tester,
    ) async {
      await pump(tester, size: const Size(900, 412));
      undo();
      await comeIn(tester);
      final at = tester.getRect(card());
      expect(at.width, 480);
      expect(at.center.dx, 450);
      await tester.tapAt(Offset(at.left - 40, at.center.dy));
      expect(done, ['page']);
      await tester.tapAt(at.center);
      expect(done, ['page']);
    });

    testWidgets('is over the bottom bar, and over the keyboard', (
      tester,
    ) async {
      const bar = SizedBox(height: 76);
      await pump(tester, bar: bar);
      say(MessageKind.done, 'Profile saved');
      await comeIn(tester);
      expect(tester.getRect(card()).bottom, 915 - 76 - 12);

      await pump(tester, bar: bar, keyboard: 300);
      say(MessageKind.done, 'Profile saved');
      await comeIn(tester);
      expect(tester.getRect(card()).bottom, 915 - 300 - 12);
    });

    testWidgets('has the title and the text apart', (tester) async {
      await pump(tester);
      news('Your order S00005 is on its way.', 'Order shipped');
      await comeIn(tester);
      final title = tester.getRect(find.text('Order shipped'));
      final text = tester.getRect(
        find.text('Your order S00005 is on its way.'),
      );
      expect(title.left, text.left);
      expect(title.bottom, lessThanOrEqualTo(text.top));
    });

    testWidgets('has only the title when there is no text', (tester) async {
      await pump(tester);
      news('', 'Order shipped');
      await comeIn(tester);
      expect(find.byType(Text), findsNWidgets(2), reason: 'it and "View"');
      expect(
        tester.widget<Text>(find.text('Order shipped')).style!.fontWeight,
        FontWeight.w500,
      );
    });

    final yellow = AppThemeColors.of(
      main: const Color(0xFFFFF3B0),
      accent: const Color(0xFFFFE88A),
      page: const Color(0xFFFFFDF2),
      text: const Color(0xFF2B2600),
    )!;

    for (final (size, text) in const [
      (Size(360, 640), 1.0),
      (Size(360, 640), 2.0),
      (Size(412, 915), 2.0),
      (Size(640, 360), 1.0),
      (Size(640, 360), 2.0),
      (Size(568, 320), 2.0),
    ]) {
      testWidgets('fits on $size with text at $text', (tester) async {
        final long = List.filled(12, 'The payment could not be seen.').join();
        await pump(
          tester,
          size: size,
          text: text,
          // That of the cart with the largest text.
          bar: const SizedBox(height: 184),
          theme: yellow,
        );
        for (final show in [
          undo,
          () => undo(
            'Samsung Galaxy S24 Ultra 5G (Titanium Violet, 12 GB / 512 GB) '
            'removed',
          ),
          news,
          () => news('Your order is on its way. ' * 2),
          () => say(MessageKind.problem, long),
          () => say(MessageKind.note, removed),
        ]) {
          show();
          await change(tester);
          expectNoOverflow(tester);
          for (final p in tester.renderObjectList<RenderBox>(
            find.descendant(of: card(), matching: find.byType(RichText)),
          )) {
            expect((p as dynamic).didExceedMaxLines, isFalse);
          }
          if (find.byType(AppPressable).evaluate().isNotEmpty) {
            final button = tester.getRect(find.byType(AppPressable));
            expect(tester.getRect(card()).contains(button.topLeft), isTrue);
            expect(tester.getRect(card()).bottom, greaterThan(button.bottom));
          }
        }
      });
    }

    testWidgets('has the button under large words on a narrow phone', (
      tester,
    ) async {
      await pump(tester, size: const Size(360, 640), text: 2);
      undo();
      await comeIn(tester);
      expect(
        tester.getRect(find.byType(AppPressable)).top,
        greaterThanOrEqualTo(tester.getRect(words).bottom),
      );
    });

    testWidgets('a long problem can be read to its end', (tester) async {
      await pump(tester, size: const Size(360, 640), text: 2);
      say(MessageKind.problem, '${'It did not work. ' * 20}Call us.');
      await comeIn(tester);
      final text = find.textContaining('Call us.');
      expect(
        tester.getRect(text).bottom,
        greaterThan(tester.getRect(card()).bottom),
      );
      await tester.dragFrom(tester.getCenter(card()), const Offset(0, -3000));
      await tester.pump();
      expect(
        tester.getRect(text).bottom,
        lessThanOrEqualTo(tester.getRect(card()).bottom),
      );
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });

    testWidgets('news has three lines at most', (tester) async {
      await pump(tester);
      news('Is it still available? ' * 12);
      await comeIn(tester);
      expect(tester.getSize(find.textContaining('Is it still')).height, 3 * 19);
    });
  });

  group('how long it stays', () {
    for (final (name, seconds) in [
      ('without a button', 4),
      ('with Undo', 5),
      ('with View', 8),
    ]) {
      testWidgets('$name: $seconds seconds', (tester) async {
        await pump(tester);
        switch (seconds) {
          case 4:
            say(MessageKind.note, 'Words');
          case 5:
            undo();
          default:
            news();
        }
        await comeIn(tester);
        await tester.pump(Duration(milliseconds: seconds * 1000 - 50));
        expect(find.byType(SnackBar), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 60));
        await leave(tester);
        expect(find.byType(SnackBar), findsNothing);
      });
    }

    testWidgets('a swipe closes it', (tester) async {
      await pump(tester);
      undo();
      await comeIn(tester);
      await tester.fling(words, const Offset(0, 200), 1000);
      await tester.pump();
      await leave(tester);
      expect(find.byType(SnackBar), findsNothing);
      expect(done, isEmpty);
    });

    testWidgets('a tap on the button closes it, and counts once', (
      tester,
    ) async {
      await pump(tester);
      undo();
      await comeIn(tester);
      await tester.tap(find.text('Undo'));
      await tester.pump(const Duration(milliseconds: 20));
      await tester.tap(find.text('Undo'), warnIfMissed: false);
      await tester.pump();
      await leave(tester);
      expect(done, ['undo $removed']);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a tap anywhere on news opens it', (tester) async {
      await pump(tester);
      news();
      await comeIn(tester);
      await tester.tap(find.text('Shipped'));
      expect(done, ['view It is on its way.']);
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a new message takes its place at once', (tester) async {
      await pump(tester);
      for (final text in ['One', 'Two', 'Three']) {
        say(MessageKind.done, text);
        await tester.pump(const Duration(milliseconds: 20));
      }
      await change(tester);
      expect(find.text('Two'), findsNothing);
      expect(find.text('Three'), findsOneWidget);
    });
  });

  group('the line', () {
    double full(WidgetTester tester) => tester
        .widget<FractionallySizedBox>(
          find.descendant(
            of: find.byType(MessageTimeLine).first,
            matching: find.byType(FractionallySizedBox),
          ),
        )
        .widthFactor!;

    testWidgets('is full at the start and empty at the end', (tester) async {
      await pump(tester);
      undo();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(full(tester), 1, reason: 'the card is still coming in');
      await tester.pump(const Duration(milliseconds: 151));
      expect(full(tester), 1);
      await tester.pump(const Duration(seconds: 1));
      expect(full(tester), closeTo(0.8, 0.01));
      await tester.pump(const Duration(seconds: 2));
      expect(full(tester), closeTo(0.4, 0.01));
      await tester.pump(const Duration(milliseconds: 1998));
      expect(full(tester), closeTo(0, 0.01));
      expect(words, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 2));
      await leave(tester);
      expect(words, findsNothing);
    });

    testWidgets('goes on with the same time on a page that opens', (
      tester,
    ) async {
      await pump(tester);
      undo();
      await comeIn(tester);
      await tester.pump(const Duration(seconds: 2));
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('Next')),
            ),
          );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text('Next'), findsOneWidget);
      expect(full(tester), closeTo(0.4, 0.01));
    });

    testWidgets('is only on a message with Undo', (tester) async {
      await pump(tester);
      news();
      await comeIn(tester);
      expect(find.byType(MessageTimeLine), findsNothing);
    });

    testWidgets('is not there with animations off, and it stays as long', (
      tester,
    ) async {
      await pump(
        tester,
        phone: const FakeAccessibilityFeatures(disableAnimations: true),
      );
      undo();
      await comeIn(tester);
      expect(find.byType(MessageTimeLine), findsNothing);
      expect(tester.getSize(card()).height, 68);
      await tester.pump(const Duration(milliseconds: 4700));
      expect(words, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      await leave(tester);
      expect(words, findsNothing);
    });

    testWidgets('a screen reader has no line, and time', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(
        tester,
        phone: const FakeAccessibilityFeatures(accessibleNavigation: true),
      );
      undo();
      await comeIn(tester);
      expect(find.byType(MessageTimeLine), findsNothing);
      await tester.pump(const Duration(minutes: 2));
      expect(words, findsOneWidget);
      tester.semantics.tap(find.semantics.byLabel('Undo'));
      await tester.pumpAndSettle();
      expect(words, findsNothing);
      expect(done, ['undo $removed']);

      // It can also be closed without using it, and a message without a button
      // still goes by itself.
      undo();
      await comeIn(tester);
      tester.semantics.performAction(
        find.semantics.byAction(SemanticsAction.dismiss),
        SemanticsAction.dismiss,
      );
      await tester.pumpAndSettle();
      expect(words, findsNothing);
      say(MessageKind.done, 'Profile saved');
      await comeIn(tester);
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(find.byType(SnackBar), findsNothing);
      semantics.dispose();
    });
  });

  group('news', () {
    Future<void> gone(WidgetTester tester) async {
      await tester.pump(const Duration(milliseconds: 5010));
      await change(tester);
    }

    testWidgets('waits for Undo, and only the newest is shown', (tester) async {
      await pump(tester);
      undo();
      await comeIn(tester);
      afterUndo(key.currentState!, () => news('First'));
      afterUndo(key.currentState!, () => news('Second'));
      await tester.pump(const Duration(seconds: 1));
      expect(words, findsOneWidget);
      await gone(tester);
      expect(words, findsNothing);
      expect(find.text('Second'), findsOneWidget);
      await tester.pump(const Duration(seconds: 9));
      await leave(tester);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('waits for the second phone as well', (tester) async {
      await pump(tester);
      undo('One removed');
      await comeIn(tester);
      afterUndo(key.currentState!, () => news('News'));
      undo('Two removed');
      await change(tester);
      expect(find.text('Two removed'), findsOneWidget);
      expect(find.text('News'), findsNothing);
      await gone(tester);
      expect(find.text('News'), findsOneWidget);
    });

    testWidgets('takes the place of any other message', (tester) async {
      await pump(tester);
      say(MessageKind.done, 'Profile saved');
      await comeIn(tester);
      afterUndo(key.currentState!, () => news('News'));
      await change(tester);
      expect(find.text('Profile saved'), findsNothing);
      expect(find.text('News'), findsOneWidget);
    });
  });
}
