import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/api.dart';
import 'package:icon_customer/screens/login/login_screen.dart';
import 'package:icon_customer/screens/login/widgets/google_button.dart';
import 'package:icon_customer/screens/login/widgets/login_code_field.dart';
import 'package:icon_customer/screens/login/widgets/login_top.dart';
import 'package:icon_customer/screens/onboarding/widgets/onboarding_picture.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/app_buttons.dart';

import '../../support/components.dart';
import '../../support/login.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final (words, address) in const [
    ('Terms', 'http://shop.test/terms-of-use'),
    ('Privacy policy', 'http://shop.test/privacy-policy'),
  ]) {
    testWidgets('"$words" at the foot opens its page', (tester) async {
      final opened = watchBrowser(tester);
      await pumpLogin(tester, FakeLogin());
      await settleLogin(tester);
      final foot = find.textContaining('By continuing you agree');
      await tester.ensureVisible(foot);
      await tester.pump();
      await tester.tapOnText(find.textRange.ofSubstring(words));
      await settleLogin(tester);
      expect(opened, [address]);
      expect(
        tester.widget<Text>(foot).textSpan!.toPlainText(),
        'By continuing you agree to the iCON Terms and Privacy policy.',
      );
    });
  }

  late FakeLogin server;
  setUp(() => server = FakeLogin());

  final getCode = loginButton('Get OTP');
  final verify = loginButton('Verify & continue');
  final change = loginButton('Change number');
  final staff = loginButton('Staff login');
  final close = loginButton('Close');
  final code = find.descendant(
    of: find.byType(LoginCodeField),
    matching: find.byType(TextField),
  );
  const short = 'Enter your 10-digit mobile number.';

  /// The field with these words for a screen reader.
  Finder field(String label) => find.descendant(
    of: find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.label == label,
    ),
    matching: find.byType(TextField),
  );
  final number = field('Mobile number');
  final name = field('Your name (new customers)');

  String typed(WidgetTester tester, Finder field) =>
      tester.widget<TextField>(field).controller!.text;

  Future<void> tap(WidgetTester tester, Finder what) async {
    // A field that was just opened is still scrolling itself into view.
    await settleLogin(tester);
    await tester.ensureVisible(what);
    await tester.pump();
    await tester.tap(what);
    await settleLogin(tester);
  }

  Future<void> toCode(WidgetTester tester) async {
    await tester.enterText(number, '9876543210');
    await tap(tester, getCode);
    expect(code, findsOneWidget);
  }

  Color edge(WidgetTester tester, Finder field) {
    final box = tester.widget<AnimatedContainer>(
      find.ancestor(of: field, matching: find.byType(AnimatedContainer)).first,
    );
    return ((box.decoration! as BoxDecoration).border! as Border).top.color;
  }

  group('the number', () {
    testWidgets('is shown with a space and sent without', (tester) async {
      await pumpLogin(tester, server);
      await tester.enterText(number, '9876543210');
      expect(typed(tester, number), '98765 43210');
      await tap(tester, getCode);
      expect(server.asked, ['code for 9876543210']);
      expect(find.textContaining('+91 98765 43210'), findsOneWidget);
    });

    testWidgets('that is pasted with +91 is the same number', (tester) async {
      await pumpLogin(tester, server);
      await tester.enterText(number, '+91 98765 43210');
      expect(typed(tester, number), '98765 43210');
      await tap(tester, getCode);
      expect(server.asked, ['code for 9876543210']);
    });

    testWidgets('that is too short is not sent, and says so', (tester) async {
      final reader = tester.ensureSemantics();
      await pumpLogin(tester, server);
      await tester.enterText(number, '98765 4');
      await tap(tester, getCode);
      expect(server.asked, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
      expect(edge(tester, number), AppThemeColors.own.danger);
      expect(
        tester.getSemantics(find.text(short)),
        isSemantics(label: short, isLiveRegion: true),
      );
      await tester.enterText(number, '98765 43');
      await tester.pump();
      expect(find.text(short), findsNothing);
      expect(find.textContaining('We’ll text you'), findsOneWidget);
      reader.dispose();
    });

    testWidgets('what the server says is shown', (tester) async {
      server.error = ApiException('Try again in a minute.');
      await pumpLogin(tester, server);
      await tester.enterText(number, '9876543210');
      await tap(tester, getCode);
      expect(find.text('Try again in a minute.'), findsOneWidget);
      expect(code, findsNothing);
    });

    testWidgets('while the server is asked everything waits', (tester) async {
      server.wait = Completer();
      await pumpLogin(tester, server);
      await tester.enterText(number, '9876543210');
      await tap(tester, getCode);
      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)),
        isA<PrimaryButton>()
            .having((b) => b.label, 'label', 'Sending…')
            .having((b) => b.onPressed, 'onPressed', isNull),
      );
      await tap(tester, staff);
      expect(find.text('Odoo login'), findsNothing);
      server.wait!.complete();
      await settleLogin(tester);
      expect(code, findsOneWidget);
    });
  });

  group('the code', () {
    testWidgets('opens its field at once, and can be pasted', (tester) async {
      await pumpLogin(tester, server);
      await toCode(tester);
      expect(tester.widget<TextField>(code).focusNode!.hasFocus, isTrue);
      expect(tester.widget<TextField>(code).autofillHints, [
        AutofillHints.oneTimeCode,
      ]);
      await tester.enterText(code, 'Your code is 482 913.');
      await settleLogin(tester);
      expect(typed(tester, code), '482913');
      for (final digit in ['4', '8', '2', '9', '1', '3']) {
        expect(find.text(digit), findsOneWidget);
      }
      // A new customer still has a name to give.
      expect(server.asked, ['code for 9876543210']);
    });

    testWidgets('is one field to a screen reader', (tester) async {
      final reader = tester.ensureSemantics();
      await pumpLogin(tester, server);
      await toCode(tester);
      await tester.enterText(code, '482');
      await settleLogin(tester);
      expect(find.bySemanticsLabel('Verification code'), findsOneWidget);
      expect(
        tester.getSemantics(code),
        isSemantics(
          label: 'Verification code',
          value: '482',
          isTextField: true,
        ),
      );
      expect(
        tester.getSemantics(name),
        isSemantics(label: 'Your name (new customers)', isTextField: true),
      );
      reader.dispose();
    });

    testWidgets('the next box is the open one', (tester) async {
      await pumpLogin(tester, server);
      await toCode(tester);
      await tester.enterText(code, '482');
      await settleLogin(tester);
      final boxes = tester
          .widgetList<AnimatedContainer>(
            find.descendant(
              of: find.byType(LoginCodeField),
              matching: find.byType(AnimatedContainer),
            ),
          )
          .map((box) => box.decoration! as BoxDecoration);
      expect(
        [for (final box in boxes) box.boxShadow!.isNotEmpty],
        [false, false, false, true, false, false],
      );
      expect(
        [for (final box in boxes) box.color == AppPalette.loginDigit],
        [true, true, true, false, false, false],
      );
    });

    testWidgets('of a shop in test mode is shown, and only then', (
      tester,
    ) async {
      await pumpLogin(tester, server);
      await toCode(tester);
      expect(find.textContaining('Test mode'), findsNothing);
      await tap(tester, change);
      server.devCode = '482913';
      await tap(tester, getCode);
      expect(find.text('Test mode · your code is 482913'), findsOneWidget);
    });

    testWidgets('goes with "Change number", and the number stays', (
      tester,
    ) async {
      await pumpLogin(tester, server);
      await toCode(tester);
      await tester.enterText(code, '482913');
      await tap(tester, change);
      expect(typed(tester, number), '98765 43210');
      await tap(tester, getCode);
      expect(typed(tester, code), '');
      expect(server.asked, ['code for 9876543210', 'code for 9876543210']);
    });
  });

  group('after a login', () {
    testWidgets('a customer goes back, logged in', (tester) async {
      final answer = await pumpLogin(tester, server);
      await toCode(tester);
      await tester.enterText(code, '482913');
      await tester.enterText(name, ' Asha ');
      await tap(tester, verify);
      expect(server.asked.last, 'login 9876543210 482913 Asha');
      expect(find.byType(LoginScreen), findsNothing);
      expect(answer.loggedIn, isTrue);
    });

    testWidgets('a member of staff goes to the first page', (tester) async {
      final answer = await pumpLogin(tester, server);
      await tap(tester, staff);
      await tester.enterText(field('Odoo login'), 'asha');
      await tester.enterText(field('Password'), 'secret');
      expect(tester.widget<TextField>(field('Password')).obscureText, isTrue);
      await tap(tester, loginButton('Log in'));
      expect(server.asked, ['staff asha secret']);
      expect(find.byType(LoginScreen), findsNothing);
      expect(find.text('First page'), findsOneWidget);
      expect(answer.loggedIn, isTrue);
    });

    testWidgets('nobody is asked for after Cancel, or beside the sheet', (
      tester,
    ) async {
      await pumpLogin(tester, server);
      await tap(tester, staff);
      await tester.enterText(field('Odoo login'), 'asha');
      await tap(tester, loginButton('Cancel'));
      expect(field('Odoo login'), findsNothing);
      await tap(tester, staff);
      expect(typed(tester, field('Odoo login')), '');
      await tester.tapAt(const Offset(200, 20));
      await settleLogin(tester);
      expect(field('Odoo login'), findsNothing);
      expect(server.asked, isEmpty);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('Close goes back without one', (tester) async {
      final answer = await pumpLogin(tester, server);
      expect(tester.getSize(close).shortestSide, greaterThanOrEqualTo(48));
      await tap(tester, close);
      expect(answer.loggedIn, isFalse);
    });

    testWidgets('no Close on a page that cannot be closed', (tester) async {
      await pumpLogin(tester, server, alone: true);
      expect(close, findsNothing);
      expect(find.byType(LoginBar), findsOneWidget);
    });
  });

  group('with Google', () {
    final google = loginButton('Continue with Google');
    final save = loginButton('Save & continue');
    final another = loginButton('Use another account');
    const asha = {'id': 1, 'name': 'Asha', 'phone_verified': false};

    setUp(() {
      server
        ..googleOn = true
        ..smsOn = false;
    });

    testWidgets('a new customer gives a number, and goes back', (tester) async {
      server.googleUser = {...asha, 'phone': null};
      final answer = await pumpLogin(tester, server);
      expect(number, findsNothing);
      expect(getCode, findsNothing);
      await tap(tester, google);
      expect(find.text('Add your mobile\u00A0number'), findsOneWidget);
      expect(staff, findsNothing);

      await tester.enterText(number, '98765 4');
      await tap(tester, save);
      expect(find.text(short), findsOneWidget);
      expect(server.asked, ['google']);

      await tester.enterText(number, '+91 98765 43210');
      await tap(tester, save);
      expect(server.asked, ['google', 'profile {phone: 9876543210}']);
      expect(find.byType(LoginScreen), findsNothing);
      expect(answer.loggedIn, isTrue);
    });

    testWidgets('a known customer goes straight back', (tester) async {
      server.googleUser = {...asha, 'phone': '9876543210'};
      final answer = await pumpLogin(tester, server);
      await tap(tester, google);
      expect(find.byType(LoginScreen), findsNothing);
      expect(answer.loggedIn, isTrue);
    });

    testWidgets('who closes the page without a number is asked again', (
      tester,
    ) async {
      server.googleUser = {...asha, 'phone': null};
      final answer = await pumpLogin(tester, server);
      await tap(tester, google);
      await tap(tester, close);
      expect(answer.loggedIn, isFalse);
      await tester.tap(find.text('First page'));
      await settleLogin(tester);
      expect(save, findsOneWidget);
      expect(google, findsNothing);
      // What the server says about the number is shown.
      server.error = ApiException('Enter a valid 10 digit mobile number.');
      await tester.enterText(number, '1234567890');
      await tap(tester, save);
      expect(
        find.text('Enter a valid 10 digit mobile number.'),
        findsOneWidget,
      );
      expect(save, findsOneWidget);
    });

    testWidgets('another account can be picked', (tester) async {
      server.googleUser = {...asha, 'phone': null};
      await pumpLogin(tester, server);
      await tap(tester, google);
      await tester.enterText(number, '98765');
      await tap(tester, another);
      expect(server.asked, ['google', 'logout']);
      expect(google, findsOneWidget);
      await tap(tester, google);
      expect(typed(tester, number), '');
    });

    testWidgets('closing the list of accounts says nothing', (tester) async {
      await pumpLogin(tester, server);
      await tap(tester, google);
      expect(find.byType(SnackBar), findsNothing);
      expect(google, findsOneWidget);
    });

    testWidgets('what went wrong is shown, and it can be tried again', (
      tester,
    ) async {
      server.error = ApiException('Google login did not work.');
      await pumpLogin(tester, server);
      await tap(tester, google);
      expect(find.text('Google login did not work.'), findsOneWidget);
      expect(
        tester.widget<GoogleButton>(find.byType(GoogleButton)).busy,
        false,
      );
      expect(
        tester.widget<GoogleButton>(find.byType(GoogleButton)).onPressed,
        isNotNull,
      );
    });

    testWidgets('while Google is open everything waits', (tester) async {
      server
        ..smsOn = true
        ..googleUser = {...asha, 'phone': '9876543210'}
        ..wait = Completer();
      await pumpLogin(tester, server);
      await tap(tester, google);
      expect(loginButton('Opening Google…'), findsOneWidget);
      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)),
        isA<PrimaryButton>()
            .having((b) => b.label, 'label', 'Get OTP')
            .having((b) => b.onPressed, 'onPressed', isNull),
      );
      server.wait!.complete();
      await settleLogin(tester);
      expect(find.byType(LoginScreen), findsNothing);
    });

    testWidgets('the number stays above the keyboard', (tester) async {
      server.googleUser = {...asha, 'phone': null};
      await pumpLogin(tester, server, screen: const Size(360, 640));
      await tap(tester, google);
      await tester.tap(number);
      await keyboard(tester, 260);
      expect(tester.getBottomLeft(save).dy, lessThanOrEqualTo(640 - 260));
    });

    for (final (phone, size, scale) in [
      ('small, text at 200%', const Size(360, 640), 2.0),
      ('on its side, text at 200%', const Size(740, 360), 2.0),
      ('a tablet', const Size(800, 1280), 1.0),
    ]) {
      testWidgets('fits $phone', (tester) async {
        server.googleUser = {...asha, 'phone': null};
        await pumpLogin(tester, server, screen: size, textScale: scale);
        expectNoOverflow(tester);
        await tap(tester, google);
        expectNoOverflow(tester);
        expect(another, findsOneWidget);
      });
    }
  });

  group('the keyboard', () {
    double strength(WidgetTester tester) => tester
        .widget<Opacity>(
          find
              .ancestor(
                of: find.byType(LoginPictures),
                matching: find.byType(Opacity),
              )
              .first,
        )
        .opacity;
    double panel(WidgetTester tester) => tester
        .getTopLeft(
          find
              .ancestor(
                of: find.byType(SingleChildScrollView),
                matching: find.byType(ClipRRect),
              )
              .first,
        )
        .dy;

    for (final (phone, size, height) in [
      ('a phone as drawn', const Size(412, 915), 336.0),
      ('a small phone', const Size(360, 640), 260.0),
    ]) {
      testWidgets('$phone: the field and its button stay above it', (
        tester,
      ) async {
        await pumpLogin(
          tester,
          server,
          screen: size,
          inset: const EdgeInsets.only(top: 24),
        );
        final rest = panel(tester);
        final line = size.height - height;
        await tester.tap(number);
        await keyboard(tester, height);
        expect(strength(tester), 0);
        expect(
          panel(tester),
          tester.getBottomLeft(find.bySemanticsLabel('iCON')).dy + 20,
        );
        expect(tester.getBottomLeft(getCode).dy, lessThanOrEqualTo(line));
        expect(tester.getTopLeft(number).dy, greaterThan(panel(tester)));

        await tester.enterText(number, '9876543210');
        await tester.tap(getCode);
        await settleLogin(tester);
        expect(tester.getBottomLeft(verify).dy, lessThanOrEqualTo(line));
        expect(tester.getTopLeft(code).dy, greaterThan(panel(tester)));
        await tester.tap(name);
        await settleLogin(tester);
        expect(tester.getBottomLeft(verify).dy, lessThanOrEqualTo(line));

        await keyboard(tester, 0);
        expect(panel(tester), rest);
        expect(strength(tester), 1);
        expect(
          tester.getTopLeft(find.text('Enter the 6-digit code')).dy,
          closeTo(rest + AppLogin.panelTop, 1),
        );
      });
    }

    testWidgets('without one the panel stays where it was scrolled to', (
      tester,
    ) async {
      await pumpLogin(tester, server, screen: const Size(360, 480));
      double heading(String words) =>
          tester.getTopLeft(find.textContaining(words)).dy;
      final top = heading('Log in or create');
      await tester.ensureVisible(getCode);
      await tester.pump();
      expect(heading('Log in or create'), lessThan(top));
      await tester.enterText(number, '9876543210');
      await settleLogin(tester);
      expect(heading('Log in or create'), lessThan(top));
      expect(number.hitTestable(), findsOneWidget);

      // The other step begins at its top, and so does the first one again.
      await tap(tester, getCode);
      expect(heading('Enter the 6-digit code'), top);
      await tap(tester, change);
      expect(heading('Log in or create'), top);
    });

    testWidgets('of the staff sheet leaves the page where it is', (
      tester,
    ) async {
      await pumpLogin(tester, server);
      final rest = panel(tester);
      await tap(tester, staff);
      await tester.tap(field('Password'));
      await keyboard(tester, 336);
      expect(strength(tester), 1);
      expect(
        tester.getBottomLeft(field('Password')).dy,
        lessThanOrEqualTo(915 - 336),
      );
      await tap(tester, loginButton('Cancel'));
      await keyboard(tester, 0);
      expect(panel(tester), rest);
    });

    testWidgets('with reduced motion nothing slides or floats', (tester) async {
      await pumpLogin(tester, server, reducedMotion: true);
      expect(find.byType(OnboardingFloat), findsNothing);
      tester.view.viewInsets = const FakeViewPadding(bottom: 336);
      await tester.pump();
      await tester.pump();
      expect(strength(tester), 0);
      expect(panel(tester), lessThan(120));
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('every phone', () {
    for (final (phone, size, scale) in [
      ('small', const Size(360, 640), 1.0),
      ('small, text at 200%', const Size(360, 640), 2.0),
      ('as drawn, text at 200%', const Size(412, 915), 2.0),
      ('on its side', const Size(915, 412), 1.0),
      ('on its side, text at 200%', const Size(740, 360), 2.0),
      ('a tablet', const Size(800, 1280), 1.0),
      ('half a screen', const Size(412, 440), 1.3),
    ]) {
      testWidgets(phone, (tester) async {
        server.devCode = '482913';
        await pumpLogin(tester, server, screen: size, textScale: scale);
        expectNoOverflow(tester);
        final wide = size.width > size.height || size.shortestSide >= 600;
        expect(
          find.byType(LoginPictures),
          wide ? findsNothing : findsOneWidget,
        );
        await tester.enterText(number, '9876543210');
        await tap(tester, getCode);
        await tester.enterText(code, '482913');
        await settleLogin(tester);
        expectNoOverflow(tester);
        expect(
          tester.getSize(verify).width,
          lessThanOrEqualTo(wide ? 480 - 48 : size.width - 48),
        );
        await tap(tester, staff);
        expectNoOverflow(tester);
        await tap(tester, loginButton('Cancel'));
        expectNoOverflow(tester);
      });
    }
  });
}
