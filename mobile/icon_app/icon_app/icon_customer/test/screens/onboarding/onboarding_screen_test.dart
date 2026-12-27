import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/animations/animated_page_indicator.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/repositories/shop_repository.dart';
import 'package:icon_customer/screens/onboarding/onboarding_screen.dart';
import 'package:icon_customer/screens/onboarding/widgets/onboarding_picture.dart';
import 'package:icon_customer/screens/onboarding/widgets/onboarding_scene_page.dart';
import 'package:icon_customer/screens/onboarding/widgets/onboarding_scenes.dart';
import 'package:icon_customer/screens/shell/main_shell_view_model.dart';
import 'package:icon_customer/screens/splash/splash_screen.dart';
import 'package:icon_customer/screens/splash/widgets/splash_sky.dart';
import 'package:icon_customer/services/preferences_service.dart';
import 'package:icon_customer/services/shop_service.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/app_buttons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/components.dart';

const _words = [
  (
    'Your mobile world,\nsimplified.',
    'Buy, sell and repair smartphones, all in one place.',
  ),
  (
    'Premium phones.\nSmarter prices.',
    'Discover new and certified refurbished smartphones at great prices.',
  ),
  (
    'Sell your phone\neffortlessly.',
    'Connect with buyers and sell your smartphone with confidence.',
  ),
  (
    'Give your phone\na second life.',
    'Find convenient smartphone repair services near you.',
  ),
];

void main() {
  setUpAll(loadAppFonts);

  late _Shop shop;
  late int done;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    setupDependencies();
    _put<ShopRepository>(shop = _Shop());
    done = 0;
  });

  final next = find.text('Next');
  final start = find.text('Get started');
  final skip = find.text('Skip');
  final button = find.byType(PrimaryButton);

  Future<void> open(
    WidgetTester tester, {
    Size screen = const Size(412, 915),
    double textScale = 1,
    double top = 48,
    double bottom = 0,
    bool reducedMotion = false,
    AssetBundle? files,
    Widget? home,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = screen;
    tester.view.viewPadding = FakeViewPadding(top: top, bottom: bottom);
    tester.view.padding = FakeViewPadding(top: top, bottom: bottom);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: reducedMotion);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: files ?? rootBundle,
        child: MaterialApp(
          theme: buildAppTheme(),
          home: home ?? OnboardingScreen(onDone: () => done++),
        ),
      ),
    );
    await tester.pump();
  }

  /// The float has no end, so there is no settling: long enough for one page.
  Future<void> turn(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
  }

  Future<void> press(WidgetTester tester, Finder of) async {
    await tester.tap(of);
    await turn(tester);
  }

  double strength(WidgetTester tester, Finder of) {
    final opacity = find.ancestor(of: of, matching: find.byType(Opacity));
    return opacity.evaluate().isEmpty
        ? 0
        : tester.widget<Opacity>(opacity.first).opacity;
  }

  /// Which of the four pages can be read, and how well.
  List<double> readable(WidgetTester tester) => [
    for (final (heading, _) in _words) strength(tester, find.text(heading)),
  ];

  Finder picture(String name) => find.byWidgetPredicate(
    (w) => w is OnboardingPicture && w.part.name == name,
  );

  /// Where a picture is seen, its float and its way in included.
  Offset seen(WidgetTester tester, String name) => tester.getCenter(
    find.descendant(of: picture(name), matching: find.byType(Image)),
  );

  group('the pages', () {
    testWidgets('have their words, in order', (tester) async {
      await open(tester);
      for (final (i, (heading, body)) in _words.indexed) {
        expect(readable(tester), [for (var j = 0; j < 4; j++) i == j ? 1 : 0]);
        expect(find.text(heading), findsOneWidget);
        expect(find.text(body), findsOneWidget);
        expect(start, i == 3 ? findsOneWidget : findsNothing);
        if (i < 3) await press(tester, next);
      }
      expect(done, 0);
    });

    testWidgets('turn with the finger, both ways, and stop at the ends', (
      tester,
    ) async {
      await open(tester);
      Future<void> swipe(double by, {Offset from = const Offset(206, 400)}) =>
          tester.flingFrom(from, Offset(by, 0), 1000).then((_) => turn(tester));
      await swipe(300);
      expect(readable(tester), [1, 0, 0, 0]);
      await swipe(-300);
      expect(readable(tester), [0, 1, 0, 0]);
      // On the words as well.
      await swipe(-300, from: const Offset(300, 640));
      expect(readable(tester), [0, 0, 1, 0]);
      await swipe(300);
      expect(readable(tester), [0, 1, 0, 0]);
      await swipe(-300);
      await swipe(-300);
      await swipe(-300);
      expect(readable(tester), [0, 0, 0, 1]);
      expect(done, 0);
    });

    testWidgets('go back without a jump when the finger does, and are never '
        'read on top of each other', (tester) async {
      await open(tester);
      final person = picture('welcome_1');
      final rest = tester.getCenter(person);
      final finger = await tester.startGesture(const Offset(350, 400));
      await finger.moveBy(const Offset(-20, 0));
      final way = <double>[];
      for (final by in [...List.filled(12, -25.0), ...List.filled(12, 25.0)]) {
        await finger.moveBy(Offset(by, 0));
        await tester.pump(const Duration(milliseconds: 16));
        way.add(tester.getCenter(person).dx);
        expect(readable(tester).where((s) => s > 0).length, lessThan(2));
      }
      for (var i = 0; i < 11; i++) {
        // The same place at the same position, there and back.
        expect(way[i], closeTo(way[22 - i], 0.01));
        // The person goes 150 for a page of 412.
        expect(way[i] - way[i + 1], closeTo(25 * 150 / 412, 0.5));
      }
      await finger.up();
      await turn(tester);
      expect(tester.getCenter(person), rest);
      expect(readable(tester), [1, 0, 0, 0]);
    });

    testWidgets('bring the small things in after the person', (tester) async {
      await open(tester);
      await tester.tap(next);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(strength(tester, picture('welcome_2')), greaterThan(0.5));
      expect(strength(tester, picture('item_parcel')), 0);
      await tester.pump(const Duration(milliseconds: 120));
      expect(strength(tester, picture('item_parcel')), inExclusiveRange(0, 1));
      await tester.pump(const Duration(milliseconds: 260));
      expect(strength(tester, picture('item_parcel')), 1);
    });
  });

  group('leaving', () {
    testWidgets('with Skip, saved once', (tester) async {
      await open(tester);
      await tester.tap(skip);
      await tester.tap(skip);
      await turn(tester);
      expect((shop.saved, done), (1, 1));
    });

    testWidgets('with Get started, saved once', (tester) async {
      await open(tester);
      for (var i = 0; i < 3; i++) {
        await press(tester, next);
      }
      expect((shop.saved, done), (0, 0));
      await tester.tap(start);
      await tester.tap(start);
      await turn(tester);
      expect((shop.saved, done), (1, 1));
    });

    testWidgets('Skip is not on the last page', (tester) async {
      await open(tester);
      for (var i = 0; i < 3; i++) {
        expect(skip, findsOneWidget);
        if (i < 2) await press(tester, next);
      }
      await tester.tap(next);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      // On its way out it can no longer be pressed.
      await tester.tapAt(const Offset(370, 76));
      await turn(tester);
      expect(done, 0);
      expect(skip, findsNothing);
    });

    testWidgets('is remembered at the next start', (tester) async {
      _put<ShopRepository>(
        ShopRepository(resolve<ShopService>(), resolve<PreferencesService>()),
      );
      Future<bool?> onboarded() async {
        final launcher = LauncherViewModel();
        await launcher.init();
        addTearDown(launcher.dispose);
        return launcher.onboarded;
      }

      expect(await onboarded(), isFalse);
      await open(tester);
      await press(tester, skip);
      expect(done, 1);
      expect(await onboarded(), isTrue);
    });
  });

  group('the float', () {
    testWidgets('moves the small things, each in its own time', (tester) async {
      await open(tester);
      final person = seen(tester, 'welcome_1');
      final ring = seen(tester, 'item_ring');
      const floating = ['item_phone', 'item_star_orange', 'item_bag'];
      final low = {for (final n in floating) n: double.infinity};
      final high = {for (final n in floating) n: -double.infinity};
      for (var i = 0; i < 120; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        for (final n in floating) {
          final y = seen(tester, n).dy;
          if (y < low[n]!) low[n] = y;
          if (y > high[n]!) high[n] = y;
        }
      }
      for (final n in floating) {
        expect(high[n]! - low[n]!, closeTo(8, 0.1), reason: n);
        expect(
          (high[n]! + low[n]!) / 2,
          closeTo(tester.getCenter(picture(n).first).dy, 8),
        );
      }
      expect(seen(tester, 'welcome_1'), person);
      expect(seen(tester, 'item_ring'), ring);
    });

    testWidgets('is on the open page only, and stops in the background', (
      tester,
    ) async {
      List<bool> playing() => [
        for (final f in tester.widgetList<OnboardingFloat>(
          find.byType(OnboardingFloat),
        ))
          f.playing,
      ];
      await open(tester);
      expect(playing(), everyElement(isTrue));
      final finger = await tester.startGesture(const Offset(350, 400));
      await finger.moveBy(const Offset(-20, 0));
      await finger.moveBy(const Offset(-100, 0));
      await tester.pump();
      // Four of the first page and four of the second.
      expect(playing().where((p) => p), hasLength(4));
      expect(playing().where((p) => !p), hasLength(4));
      await finger.up();
      await turn(tester);

      final binding = tester.binding;
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        binding.handleAppLifecycleStateChanged(state);
      }
      binding.scheduleForcedFrame();
      await tester.pump();
      expect(playing(), everyElement(isFalse));
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
      expect(playing(), everyElement(isTrue));
    });
  });

  testWidgets('with reduced motion nothing floats or slides, and the new page '
      'is simply there', (tester) async {
    await open(tester, reducedMotion: true);
    final rest = seen(tester, 'item_phone');
    await tester.pump(const Duration(seconds: 3));
    expect(seen(tester, 'item_phone'), rest);
    expect(find.byType(OnboardingFloat), findsNothing);

    await tester.tap(next);
    await tester.pump();
    expect(readable(tester), [0, 1, 0, 0]);
    expect(strength(tester, picture('item_parcel')), 1);

    // With the finger it is one page or the other, and in its place.
    final person = tester.getCenter(picture('welcome_2'));
    final finger = await tester.startGesture(const Offset(350, 400));
    await finger.moveBy(const Offset(-20, 0));
    for (var i = 0; i < 12; i++) {
      await finger.moveBy(const Offset(-25, 0));
      await tester.pump();
      expect(readable(tester)..sort(), [0, 0, 0, 1]);
      if (readable(tester)[1] == 1) {
        expect(
          tester.getCenter(picture('welcome_2')).dx,
          closeTo(person.dx, 0.01),
        );
      }
    }
    await finger.up();
    await tester.pumpAndSettle();
    await tester.tap(next);
    await tester.pumpAndSettle();
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect((shop.saved, done), (1, 1));
  });

  testWidgets('pictures that cannot be read are left out', (tester) async {
    await open(tester, files: _NoPictures());
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
    for (var i = 0; i < 3; i++) {
      expect(find.text(_words[i].$2), findsOneWidget);
      await press(tester, next);
    }
    await press(tester, start);
    expect(done, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('every picture is in the app', (tester) async {
    for (final part in [
      AppWelcome.background,
      for (final page in AppWelcome.pages) ...page,
    ]) {
      final file = await tester.runAsync(
        () => rootBundle.load(OnboardingPicture.asset(part)),
      );
      expect(file!.lengthInBytes, greaterThan(0), reason: part.name);
    }
  });

  testWidgets('a screen reader hears one page, and then the buttons', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await open(tester);
    List<String> heard() => [
      for (final node in tester.semantics.simulatedAccessibilityTraversal())
        if (node.label.isNotEmpty) node.label,
    ];
    for (final (i, scene) in onboardingScenes.indexed) {
      expect(heard(), [
        'iCON',
        scene.description,
        _words[i].$1,
        _words[i].$2,
        'Page ${i + 1} of 4',
        i == 3 ? 'Get started' : 'Next',
        if (i < 3) 'Skip',
      ]);
      expect(
        tester.getSemantics(find.text(_words[i].$1)),
        isSemantics(isHeader: true),
      );
      if (i < 3) await press(tester, next);
    }
    handle.dispose();
  });

  group('the measurements', () {
    testWidgets('are those of the drawing at 412 by 915', (tester) async {
      await open(tester);
      expect(
        tester.getRect(find.byType(SplashSky)),
        const Rect.fromLTWH(0, 0, 412, 310),
      );
      expect(
        tester.getRect(picture('background')),
        const Rect.fromLTWH(0, 0, 412, 620),
      );
      for (var i = 0; i < 4; i++) {
        for (final part in AppWelcome.pages[i]) {
          expect(
            tester.getRect(
              find
                  .ancestor(
                    of: picture(part.name),
                    matching: find.byType(Opacity),
                  )
                  .first,
            ),
            rectMoreOrLessEquals(part.place, epsilon: 0.01),
            reason: '${part.name} on page ${i + 1}',
          );
        }
        if (i < 3) await press(tester, next);
      }
      expect(tester.getRect(button), const Rect.fromLTRB(24, 823, 388, 879));
      final heading = tester.getRect(find.text(_words[3].$1));
      final body = tester.getRect(find.text(_words[3].$2));
      expect(heading.topLeft, const Offset(24, 583 + 32));
      expect(heading.height, 76);
      expect(body.top - heading.bottom, 10);
      expect(body.height, 48);
      expect(tester.getRect(find.byType(AnimatedPageIndicator)).left + 4, 24);
    });

    testWidgets('the text is set in two lines of about one length', (
      tester,
    ) async {
      await open(tester);
      for (var i = 0; i < 4; i++) {
        final box = tester.renderObject<RenderBox>(find.text(_words[i].$2));
        final style = tester.widget<Text>(find.text(_words[i].$2)).style!;
        final painter = TextPainter(
          text: TextSpan(text: _words[i].$2, style: style),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: box.constraints.maxWidth);
        final lines = painter.computeLineMetrics();
        expect(lines, hasLength(2));
        expect(lines[1].width / lines[0].width, inInclusiveRange(0.55, 1.6));
        painter.dispose();
        if (i < 3) await press(tester, next);
      }
    });

    for (final (screen, type, top, bottom) in const [
      (Size(360, 800), 1.0, 24.0, 24.0),
      (Size(360, 640), 1.0, 24.0, 48.0),
      (Size(320, 568), 1.0, 20.0, 0.0),
      (Size(360, 800), 1.6, 24.0, 24.0),
      (Size(360, 640), 1.6, 24.0, 48.0),
      (Size(360, 640), 2.0, 24.0, 48.0),
      (Size(320, 480), 3.0, 24.0, 48.0),
      (Size(412, 915), 2.0, 48.0, 24.0),
      (Size(800, 1280), 1.0, 24.0, 24.0),
      (Size(1280, 800), 1.0, 24.0, 24.0),
      (Size(915, 412), 1.0, 24.0, 24.0),
      (Size(667, 375), 1.6, 0.0, 21.0),
    ]) {
      testWidgets('leave everything apart at ${screen.width.round()} x '
          '${screen.height.round()}, type $type', (tester) async {
        await open(
          tester,
          screen: screen,
          textScale: type,
          top: top,
          bottom: bottom,
        );
        final sideways = screen.width > screen.height;
        for (var i = 0; i < 4; i++) {
          final pill = tester.getRect(button);
          expect(pill.bottom, closeTo(screen.height - bottom - 36, 0.01));
          expect(pill.height, 56);
          expect(pill.right, screen.width - 24);
          final dots = tester.getRect(find.byType(AnimatedPageIndicator));
          expect(dots.bottom, lessThan(pill.top));

          // The words end above the dots, or scroll there.
          final words = tester.getRect(
            find.ancestor(
              of: find.text(_words[i].$1),
              matching: find.byType(SingleChildScrollView),
            ),
          );
          expect(words.bottom, lessThan(dots.top));
          expect(words.height, greaterThan(38));
          await tester.dragFrom(words.center, const Offset(0, -900));
          await tester.pump();
          expect(
            tester.getRect(find.text(_words[i].$2)).bottom,
            lessThanOrEqualTo(words.bottom),
          );

          // The people, as they are drawn, between the logo and the panel.
          final person = AppWelcome.pages[i].singleWhere((p) => p.person);
          final at = tester.getRect(picture(person.name));
          final scale = at.width / person.place.width;
          expect(scale, inInclusiveRange(0.2, 1.5));
          final floor = sideways ? screen.height - bottom : words.top - 32;
          final soles = at.bottom - (person.place.bottom - 557) * scale;
          expect(soles, closeTo(floor - 26, 0.6));
          expect(
            soles - (557 - 138) * scale,
            greaterThanOrEqualTo(top + 4 + 48 - 0.01),
          );
          if (sideways) {
            expect(pill.left, greaterThan(screen.width / 2));
            expect(at.center.dx, lessThan(screen.width / 2));
          }
          expect(tester.takeException(), isNull);
          if (i < 3) await press(tester, next);
        }
      });
    }
  });

  testWidgets('after the splash the sky is in the same place, and there at '
      'once', (tester) async {
    await open(tester, home: _Start(onDone: () => done++));
    final before = tester.getRect(find.byType(SplashSky));
    await tester.pump(const Duration(milliseconds: 1810));
    await tester.pump();
    final skies = find.byType(SplashSky);
    expect(skies, findsNWidgets(2));
    expect(tester.getRect(skies.first), before);
    expect(tester.getRect(skies.last), before);
    expect(tester.widgetList<SplashSky>(skies).map((s) => s.fades), [
      true,
      false,
    ]);
    // One over the other, they hide what is behind them all the way.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      var through = 1.0;
      for (final screen in [SplashScreen, OnboardingScreen]) {
        final fade = find.ancestor(
          of: find.byType(screen),
          matching: find.descendant(
            of: find.byType(_Start),
            matching: find.byType(FadeTransition),
          ),
        );
        through *= 1 - tester.widget<FadeTransition>(fade.first).opacity.value;
      }
      expect(through, lessThan(0.03));
    }
    await tester.pump(const Duration(milliseconds: 400));
    expect(readable(tester), [1, 0, 0, 0]);
  });

  testWidgets('the pictures of page 1 are read during the splash, and those of '
      'page 2 before it opens', (tester) async {
    imageCache.clear();
    imageCache.clearLiveImages();
    Future<void> reading() => tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 700)),
    );
    bool there(String name) =>
        tester
            .widget<RawImage>(
              find.descendant(
                of: picture(name),
                matching: find.byType(RawImage),
              ),
            )
            .image !=
        null;

    await open(tester, home: _Start(onDone: () => done++));
    for (var i = 0; i < 3; i++) {
      await reading();
      await tester.pump(const Duration(milliseconds: 10));
    }
    await tester.pump(const Duration(milliseconds: 1790));
    expect(find.byType(OnboardingScreen), findsOneWidget);
    for (final part in [AppWelcome.background, ...AppWelcome.pages[0]]) {
      expect(there(part.name), isTrue, reason: part.name);
    }

    await reading();
    await tester.tap(next);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    for (final part in AppWelcome.pages[1]) {
      final on2 = find.descendant(
        of: find.byWidgetPredicate(
          (w) => w is OnboardingScenePage && w.index == 1,
        ),
        matching: picture(part.name),
      );
      expect(
        tester
            .widget<RawImage>(
              find.descendant(of: on2, matching: find.byType(RawImage)),
            )
            .image,
        isNotNull,
        reason: part.name,
      );
    }
    await turn(tester);
  });
}

void _put<T extends Object>(T fake) {
  if (sl.isRegistered<T>()) sl.unregister<T>();
  sl.registerSingleton<T>(fake);
}

class _Shop implements ShopRepository {
  int saved = 0;

  @override
  Future<void> markOnboardingComplete() async => saved++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// What `main.dart` does at a first start.
class _Start extends StatefulWidget {
  final VoidCallback onDone;
  const _Start({required this.onDone});

  @override
  State<_Start> createState() => _StartState();
}

class _StartState extends State<_Start> {
  bool _played = false;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: AppMotion.of(context, AppMotion.screen),
    switchInCurve: AppMotion.curve,
    switchOutCurve: AppMotion.curve,
    child: KeyedSubtree(
      key: ValueKey(_played),
      child: _played
          ? OnboardingScreen(onDone: widget.onDone)
          : SplashScreen(onFinished: () => setState(() => _played = true)),
    ),
  );
}

/// The app's files without any picture.
class _NoPictures extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      key.endsWith('.webp') || key.endsWith('.png')
      ? throw FlutterError('Unable to load asset: "$key".')
      : rootBundle.load(key);
}
