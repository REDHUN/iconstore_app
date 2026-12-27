import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/screens/splash/splash_screen.dart';
import 'package:icon_customer/screens/splash/widgets/splash_mark.dart';
import 'package:icon_customer/screens/splash/widgets/splash_sky.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:lottie/lottie.dart';

import '../../support/components.dart';

void main() {
  setUpAll(loadAppFonts);

  final next = find.text('the app');
  final line = find.byType(LinearProgressIndicator);
  final drawing = find.byType(Lottie);
  final words = find.text('Buy · Sell · Repair');

  /// The finished logo, as a picture.
  final still = find.descendant(
    of: find.byType(SplashMark),
    matching: find.byType(Image),
  );

  double strength(WidgetTester tester, Finder of) => tester
      .widget<FadeTransition>(
        find.ancestor(of: of, matching: find.byType(FadeTransition)).first,
      )
      .opacity
      .value;

  double progress(WidgetTester tester) =>
      tester.widget<Lottie>(drawing).controller!.value;

  Future<void> wait(WidgetTester tester, int milliseconds) =>
      tester.pump(Duration(milliseconds: milliseconds));

  group('the app opens', () {
    testWidgets('after 1.8 seconds when it is ready', (tester) async {
      await _start(tester);
      await wait(tester, 1790);
      expect(next, findsNothing);
      await wait(tester, 20);
      await tester.pumpAndSettle();
      expect(next, findsOneWidget);
      expect(find.byType(SplashScreen), findsNothing);
    });

    testWidgets('when it becomes ready, if that is later', (tester) async {
      final launcher = await _start(tester, ready: false);
      await wait(tester, 2000);
      expect(next, findsNothing);
      launcher.setReady();
      await tester.pumpAndSettle();
      expect(next, findsOneWidget);
    });
  });

  group('the line', () {
    testWidgets('is only there on a slow start', (tester) async {
      final launcher = await _start(tester, ready: false);
      await wait(tester, 2450);
      expect(line, findsNothing);
      await wait(tester, 100);
      await tester.pump();
      expect(line, findsOneWidget);
      launcher.setReady();
      await tester.pumpAndSettle();
      expect(next, findsOneWidget);
    });

    testWidgets('is not there on an ordinary start', (tester) async {
      await _start(tester);
      for (var i = 0; i < 30; i++) {
        await wait(tester, 100);
        expect(line, findsNothing);
      }
      expect(next, findsOneWidget);
    });
  });

  testWidgets('the logo plays once and rests on its last picture', (
    tester,
  ) async {
    final launcher = await _start(tester, ready: false);
    await tester.pump();
    var last = 0.0;
    for (var i = 0; i < 18; i++) {
      await wait(tester, 100);
      expect(progress(tester), greaterThan(last));
      last = progress(tester);
    }
    expect(last, closeTo(1, 0.001));
    for (var i = 0; i < 30; i++) {
      await wait(tester, 100);
      expect(progress(tester), 1);
    }
    expect(still, findsNothing);
    launcher.setReady();
    await tester.pumpAndSettle();
  });

  testWidgets('a file that is ready late is not waited for', (tester) async {
    await _start(tester, files: _Files(late: const Duration(seconds: 1)));
    await wait(tester, 990);
    expect(tester.widget<Lottie>(drawing).composition, isNull);
    await wait(tester, 20);
    await tester.pump();
    expect(tester.widget<Lottie>(drawing).composition, isNotNull);
    expect(progress(tester), closeTo(1010 / 1800, 0.02));
    await wait(tester, 800);
    await tester.pumpAndSettle();
    expect(next, findsOneWidget);
  });

  testWidgets('the words come at the end', (tester) async {
    final launcher = await _start(tester, ready: false);
    await wait(tester, 1440);
    expect(strength(tester, words), 0);
    await wait(tester, 200);
    expect(strength(tester, words), inExclusiveRange(0, 1));
    await wait(tester, 220);
    expect(strength(tester, words), 1);
    launcher.setReady();
    await tester.pumpAndSettle();
  });

  testWidgets('with reduced motion everything is there at once, and leaving '
      'gives no error', (tester) async {
    final launcher = await _start(tester, ready: false, reducedMotion: true);
    expect(still, findsOneWidget);
    expect(drawing, findsNothing);
    expect(strength(tester, words), 1);
    await wait(tester, 2550);
    await tester.pump();
    expect(tester.widget<LinearProgressIndicator>(line).value, isNotNull);
    launcher.setReady();
    await tester.pumpAndSettle();
    expect(next, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('the still logo is shown, and the app still opens, when the file', () {
    for (final (what, contents) in [
      ('is missing', null),
      ('is cut off', '{"v":"5.7.4","fr":60,"ip":0,"op":108,"w":360,"lay'),
      ('is something else', '<html></html>'),
      ('is empty', ''),
      ('has nothing in it', '{}'),
    ]) {
      testWidgets(what, (tester) async {
        await _start(tester, files: _Files(animation: contents, own: true));
        await tester.pump();
        expect(still, findsOneWidget);
        expect(drawing, findsNothing);
        await wait(tester, 1810);
        await tester.pumpAndSettle();
        expect(next, findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('a screen reader hears the name once, and no sky or line', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    for (final reduced in [false, true]) {
      final launcher = await _start(
        tester,
        ready: false,
        reducedMotion: reduced,
      );
      await wait(tester, 2600);
      await tester.pump();
      final heard = <String>[];
      void listen(SemanticsNode node) {
        if (node.label.isNotEmpty) heard.add(node.label);
        node.visitChildren((child) {
          listen(child);
          return true;
        });
      }

      listen(tester.getSemantics(find.byType(SplashScreen)));
      expect(heard, ['iCON Store', 'Buy · Sell · Repair']);
      launcher.setReady();
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
    }
    handle.dispose();
  });

  group('the measurements', () {
    testWidgets('are those of the drawing at 412 by 915', (tester) async {
      await _start(tester, ready: false);
      await wait(tester, 2600);
      await tester.pump();
      expect(
        tester.getRect(find.byType(SplashSky)),
        const Rect.fromLTWH(0, 0, 412, 310),
      );
      expect(
        tester.getRect(find.byType(SplashMark)),
        rectMoreOrLessEquals(
          Rect.fromCenter(
            center: const Offset(206, 445.5),
            width: 360,
            height: 240,
          ),
        ),
      );
      expect(tester.getRect(words).bottom, 915 - 56);
      expect(tester.getSize(line), const Size(104, 3));
      expect(tester.getRect(line).bottom, 915 - 100);
      await _leave(tester);
    });

    testWidgets('are taken above the phone\'s own buttons', (tester) async {
      await _start(tester, ready: false, buttons: 48);
      await wait(tester, 2600);
      await tester.pump();
      expect(tester.getRect(words).bottom, 915 - 48 - 56);
      expect(tester.getRect(line).bottom, 915 - 48 - 100);
      await _leave(tester);
    });

    for (final (screen, type) in const [
      (Size(360, 640), 1.0),
      (Size(360, 800), 1.6),
      (Size(360, 800), 3.0),
      (Size(915, 412), 1.0),
      (Size(915, 412), 1.6),
      (Size(412, 400), 1.0),
      (Size(800, 1280), 1.0),
      (Size(1280, 800), 1.6),
    ]) {
      testWidgets('leave everything apart at ${screen.width.round()} x '
          '${screen.height.round()}, type $type', (tester) async {
        await _start(
          tester,
          ready: false,
          screen: screen,
          textScale: type,
          buttons: 24,
        );
        await wait(tester, 2600);
        await tester.pump();
        final sky = tester.getRect(find.byType(SplashSky));
        final logo = tester.getRect(find.byType(SplashMark));
        final bar = tester.getRect(line);
        final said = tester.getRect(words);
        if (screen.height < screen.width * 2) {
          expect(sky.height, lessThanOrEqualTo(screen.height / 3));
        }
        const hair = 0.01;
        expect(sky.bottom, lessThanOrEqualTo(logo.top + hair));
        expect(logo.bottom, lessThanOrEqualTo(bar.top + hair));
        expect(bar.bottom, lessThanOrEqualTo(said.top + hair));
        expect(logo.width, inInclusiveRange(150, 420));
        expect(logo.width / logo.height, closeTo(1.5, 0.01));
        expect(logo.center.dx, closeTo(screen.width / 2, hair));
        expect(tester.takeException(), isNull);
        await _leave(tester);
      });
    }
  });
}

/// Takes the splash away before its clocks have run out.
Future<void> _leave(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

Future<_LauncherState> _start(
  WidgetTester tester, {
  bool ready = true,
  bool reducedMotion = false,
  Size screen = const Size(412, 915),
  double textScale = 1,
  double buttons = 0,
  AssetBundle? files,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = screen;
  tester.view.viewPadding = FakeViewPadding(top: 24, bottom: buttons);
  tester.view.padding = FakeViewPadding(top: 24, bottom: buttons);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: reducedMotion);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    DefaultAssetBundle(
      bundle: files ?? _Files(),
      child: MaterialApp(
        theme: buildAppTheme(),
        home: _Launcher(ready: ready),
      ),
    ),
  );
  await tester.pump();
  return tester.state<_LauncherState>(find.byType(_Launcher));
}

/// What `main.dart` does with the splash, with one screen to go to.
class _Launcher extends StatefulWidget {
  final bool ready;
  const _Launcher({required this.ready});

  @override
  State<_Launcher> createState() => _LauncherState();
}

class _LauncherState extends State<_Launcher> {
  late bool _ready = widget.ready;
  bool _played = false;

  void setReady() => setState(() => _ready = true);

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: AppMotion.of(context, AppMotion.screen),
    child: _played && _ready
        ? const Scaffold(body: Text('the app'))
        : SplashScreen(
            ready: _ready,
            onFinished: () => setState(() => _played = true),
          ),
  );
}

/// The app's files, but for the animation when a test has its own.
class _Files extends CachingAssetBundle {
  final String? animation;
  final bool own;
  final Duration? late;

  _Files({this.animation, this.own = false, this.late});

  @override
  Future<ByteData> load(String key) async {
    if (key != SplashMark.animation) return rootBundle.load(key);
    if (late case final wait?) await Future<void>.delayed(wait);
    if (!own) return rootBundle.load(key);
    if (animation case final words?) {
      return ByteData.sublistView(utf8.encode(words));
    }
    throw FlutterError('Unable to load asset: "$key".');
  }
}
