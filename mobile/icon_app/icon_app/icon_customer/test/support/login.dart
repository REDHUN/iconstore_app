import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/repositories/auth_repository.dart';
import 'package:icon_customer/screens/login/login_screen.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/app_pressable.dart';
import 'package:provider/provider.dart';

/// A shop's server that knows one code, and writes down what it is asked.
class FakeLogin implements AuthRepository {
  final asked = <String>[];

  /// The code in the answer, as a shop in test mode sends it.
  String? devCode;
  Object? error;

  /// While this is set the server does not answer.
  Completer<void>? wait;
  String role = 'customer';

  /// The ways to log in of this build.
  @override
  bool googleOn = false;
  @override
  bool smsOn = true;

  /// The customer that Google says it is. Null closes the list of accounts.
  Map<String, dynamic>? googleUser;

  String? _token;

  @override
  bool get hasToken => _token != null;

  Future<Map<String, dynamic>> _answer(
    String question,
    Map<String, dynamic> answer,
  ) async {
    asked.add(question);
    await wait?.future;
    if (error case final error?) throw error;
    return answer;
  }

  @override
  Future<Map<String, dynamic>> requestOtp(String phone) =>
      _answer('code for $phone', {'dev_code': ?devCode});

  @override
  Future<Map<String, dynamic>> verifyOtp({
    required String phone,
    required String code,
    String? name,
  }) => _answer('login $phone $code $name', {
    'token': 'a',
    'role': role,
    'user': {'id': 1},
  });

  @override
  Future<Map<String, dynamic>?> googleLogin() async {
    final answer = await _answer('google', {
      'token': 'a',
      'role': 'customer',
      'user': googleUser,
    });
    return googleUser == null ? null : answer;
  }

  @override
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> values) =>
      _answer('profile $values', {...?googleUser, ...values});

  @override
  Future<Map<String, dynamic>> staffLogin({
    required String login,
    required String password,
  }) => _answer('staff $login $password', {
    'token': 'a',
    'user': {'id': 2},
  });

  @override
  Future<void> saveToken(String? token) async => _token = token;
  @override
  Future<void> logout() async {
    asked.add('logout');
    _token = null;
  }

  @override
  Future<void> deleteAccount() async {
    await _answer('delete', const {});
    _token = null;
  }

  @override
  String baseUrl = 'http://shop.test';

  @override
  Future<void> saveRole(String role) async {}
  @override
  Future<void> syncPushToken() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The web pages that are opened from now on. With [works] false the phone has
/// nothing to open them with.
List<String> watchBrowser(WidgetTester tester, {bool works = true}) {
  const browser = MethodChannel('plugins.flutter.io/url_launcher');
  final opened = <String>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(browser, (call) async {
    if (call.method == 'launch') {
      opened.add('${(call.arguments as Map)['url']}');
    }
    return works;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(browser, null));
  return opened;
}

/// What [ensureLoggedIn] said, once the page is gone.
class LoginAnswer {
  bool? loggedIn;
}

/// Opens the login page over a first page, as a button that needs a customer
/// does. With [alone] it is the first page itself, and cannot be closed.
Future<LoginAnswer> pumpLogin(
  WidgetTester tester,
  FakeLogin server, {
  Size screen = const Size(412, 915),
  EdgeInsets inset = const EdgeInsets.only(top: 48),
  double textScale = 1,
  bool reducedMotion = false,
  bool alone = false,
  AppColors? theme,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = screen;
  tester.view.viewPadding = tester.view.padding = FakeViewPadding(
    left: inset.left,
    top: inset.top,
    right: inset.right,
    bottom: inset.bottom,
  );
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: reducedMotion);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  final answer = LoginAnswer();
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => AuthState(server),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme == null ? buildAppTheme() : buildAppTheme(theme),
        home: alone
            ? const LoginScreen()
            : Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () async =>
                        answer.loggedIn = await ensureLoggedIn(context),
                    child: const Text('First page'),
                  ),
                ),
              ),
      ),
    ),
  );
  if (!alone) await tester.tap(find.text('First page'));
  await settleLogin(tester);
  return answer;
}

/// The pictures float for ever, so there is no settling: time enough for a page,
/// a sheet and the panel.
Future<void> settleLogin(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Opens or closes the phone's keyboard.
Future<void> keyboard(WidgetTester tester, double height) async {
  tester.view.viewInsets = FakeViewPadding(bottom: height);
  await settleLogin(tester);
}

/// A button by its words, also where the words stand twice.
Finder loginButton(String label) => find.byWidgetPredicate(
  (w) => w is AppPressable && w.semanticLabel == label,
);
