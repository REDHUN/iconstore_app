import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/screens/profile/profile_screen.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:provider/provider.dart';

import '../../support/login.dart';

void main() {
  late FakeLogin server;
  final phone = find.widgetWithText(TextFormField, 'Mobile number *');
  final save = find.widgetWithText(FilledButton, 'Save');

  Future<void> pump(WidgetTester tester, Map<String, dynamic> user) async {
    server = FakeLogin()
      ..googleOn = true
      ..googleUser = {
        'id': 1,
        'name': 'Asha',
        'street': '12 MG Road',
        'city': 'Kochi',
        'zip': '682001',
        ...user,
      };
    final auth = AuthState(server);
    await auth.googleLogin();
    server.asked.clear();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: auth,
        child: MaterialApp(theme: buildAppTheme(), home: const ProfileScreen()),
      ),
    );
  }

  testWidgets('a number that was typed in can be put right', (tester) async {
    await pump(tester, {'phone': '9876543210', 'phone_verified': false});
    expect(find.text('98765 43210'), findsOneWidget);
    await tester.enterText(phone, '98765');
    await tester.tap(save);
    await tester.pump();
    expect(server.asked, isEmpty);
    expect(find.text('Enter your 10-digit mobile number.'), findsOneWidget);
    await tester.enterText(phone, '9876543211');
    await tester.tap(save);
    await tester.pump();
    expect(server.asked.single, contains('phone: 9876543211'));
  });

  for (final (who, user) in [
    ('that the customer logs in with', {'phone_verified': true}),
    ('from an older server', const <String, dynamic>{}),
  ]) {
    testWidgets('a number $who cannot be changed', (tester) async {
      await pump(tester, {'phone': '9876543210', ...user});
      expect(phone, findsNothing);
      await tester.tap(save);
      await tester.pump();
      expect(server.asked.single, isNot(contains('phone')));
    });
  }
}
