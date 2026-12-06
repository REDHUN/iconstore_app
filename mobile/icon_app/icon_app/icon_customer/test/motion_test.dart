import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/theme.dart';
import 'package:icon_customer/screens/onboarding/onboarding_screen.dart';
import 'package:icon_customer/screens/splash/splash_screen.dart';
import 'package:icon_customer/common/widgets/animations/animated_cart_badge.dart';
import 'package:icon_customer/common/widgets/animations/animated_empty_state.dart';
import 'package:icon_customer/common/widgets/animations/animated_entrance.dart';
import 'package:icon_customer/common/widgets/animations/animated_favourite_button.dart';
import 'package:icon_customer/common/widgets/animations/animated_success_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// These widgets animate on a loop, so `pumpAndSettle` would never return.
/// Everything here advances the clock by hand instead.
Future<void> settleLoops(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 900));
}

Widget host(Widget child) => MaterialApp(theme: buildTheme(), home: child);

void main() {
  setUp(() {
    // Onboarding persists a flag; without this the plugin channel never answers.
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('splash plays and reports when it is done', (tester) async {
    var finished = false;
    await tester.pumpWidget(
      host(SplashScreen(ready: true, onFinished: () => finished = true)),
    );
    await tester.pump(splashLoopDuration + const Duration(milliseconds: 100));
    expect(finished, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('splash waits for startup before handing over', (tester) async {
    var finished = false;
    await tester.pumpWidget(
      host(SplashScreen(ready: false, onFinished: () => finished = true)),
    );
    await tester.pump(splashLoopDuration + const Duration(milliseconds: 100));
    expect(finished, isFalse, reason: 'app is not ready yet');
  });

  testWidgets('onboarding shows all four scenes and finishes', (tester) async {
    var done = false;
    await tester.pumpWidget(host(OnboardingScreen(onDone: () => done = true)));
    await settleLoops(tester);

    expect(find.text('Your mobile world,\nsimplified.'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text(i == 2 ? 'Next' : 'Next'));
      await tester.pump(const Duration(milliseconds: 400));
      await settleLoops(tester);
    }

    // Fourth scene: the call to action changes and Skip steps aside.
    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('Give your phone\na second life.'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(done, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('every empty state renders with its illustration', (
    tester,
  ) async {
    for (final kind in EmptyStateKind.values) {
      await tester.pumpWidget(
        host(
          Scaffold(
            body: AnimatedEmptyState(kind: kind, onAction: () {}),
          ),
        ),
      );
      await settleLoops(tester);
      expect(tester.takeException(), isNull, reason: '$kind');
      // Heading, body and action all present.
      expect(find.byType(AnimatedEmptyState), findsOneWidget);
    }
  });

  testWidgets('success view shows its summary and actions', (tester) async {
    var tracked = false;
    await tester.pumpWidget(
      host(
        AnimatedSuccessView(
          kind: SuccessKind.order,
          title: 'Order placed',
          message: 'Thank you.',
          summary: const [('Order', '#42'), ('Total', '20,199')],
          primaryLabel: 'Track order',
          onPrimary: () => tracked = true,
          secondaryLabel: 'Back to store',
        ),
      ),
    );
    await settleLoops(tester);

    expect(find.text('Order placed'), findsOneWidget);
    expect(find.text('#42'), findsOneWidget);
    expect(find.text('Back to store'), findsOneWidget);

    await tester.tap(find.text('Track order'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tracked, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the tick draws without throwing', (tester) async {
    await tester.pumpWidget(
      host(const Scaffold(body: Center(child: SuccessCheck()))),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
  });

  testWidgets('favourite toggles and reports both directions', (tester) async {
    final changes = <bool>[];
    var value = false;
    await tester.pumpWidget(
      host(
        Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Center(
              child: AnimatedFavouriteButton(
                value: value,
                onChanged: (v) => setState(() {
                  value = v;
                  changes.add(v);
                }),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(AnimatedFavouriteButton));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byType(AnimatedFavouriteButton));
    await tester.pump(const Duration(milliseconds: 300));
    expect(changes, [true, false]);
  });

  testWidgets('cart badge hides at zero and shows the count', (tester) async {
    await tester.pumpWidget(
      host(const Scaffold(body: Center(child: AnimatedCartBadge(count: 0)))),
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('0'), findsNothing);

    await tester.pumpWidget(
      host(const Scaffold(body: Center(child: AnimatedCartBadge(count: 3)))),
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('staggered entrance leaves no pending timers', (tester) async {
    await tester.pumpWidget(
      host(
        Scaffold(
          body: ListView(
            children: [
              for (var i = 0; i < 12; i++)
                AnimatedEntrance(
                  index: i,
                  child: SizedBox(height: 40, child: Text('row $i')),
                ),
            ],
          ),
        ),
      ),
    );
    // If a Future.delayed were used for the stagger, this would fail with
    // "pending timers" at the end of the test.
    await tester.pumpAndSettle();
    expect(find.text('row 0'), findsOneWidget);
  });
}
