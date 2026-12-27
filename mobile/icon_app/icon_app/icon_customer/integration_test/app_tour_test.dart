// Drives the real app on a device or emulator against a real iCON backend.
// Run: ops/testing/Watch-FlutterE2E.cmd (needs the backend with login codes in test mode).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:icon_customer/main.dart' as app;

late WidgetTester t;
late IntegrationTestWidgetsFlutterBinding binding;
int shotNo = 0;
final failures = <String>[];

Future<void> wait([double seconds = 1]) async {
  final end = DateTime.now().add(Duration(milliseconds: (seconds * 1000).round()));
  while (DateTime.now().isBefore(end)) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<bool> waitFor(Finder finder, {double seconds = 15}) async {
  final end = DateTime.now().add(Duration(milliseconds: (seconds * 1000).round()));
  while (DateTime.now().isBefore(end)) {
    await t.pump(const Duration(milliseconds: 200));
    if (finder.evaluate().isNotEmpty) return true;
  }
  return false;
}

List<String> visibleTexts() {
  final seen = <String>{};
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? w.textSpan?.toPlainText() ?? '').replaceAll('\n', ' ').trim();
    if (s.isNotEmpty) seen.add(s);
  }
  for (final e in find.byType(EditableText).evaluate()) {
    seen.add('[field:${(e.widget as EditableText).controller.text}]');
  }
  return seen.toList();
}

Future<void> shot(String name) async {
  shotNo++;
  final id = '${shotNo.toString().padLeft(2, '0')}_$name';
  try {
    await binding.takeScreenshot(id);
  } catch (e) {
    debugPrint('QA SHOT-FAILED $id: $e');
  }
  debugPrint('QA SCREEN $id: ${visibleTexts().take(70).join(' | ')}');
}

Future<void> step(String name, Future<void> Function() body) async {
  try {
    await body();
    debugPrint('QA STEP OK $name');
  } catch (e) {
    failures.add('$name: $e');
    debugPrint('QA STEP FAIL $name: ${e.toString().split('\n').first}');
  }
  await shot(name);
}

Finder textFinder(String text) {
  final exact = find.text(text);
  return exact.evaluate().isNotEmpty ? exact : find.textContaining(text);
}

Future<void> tapText(String text, {double after = 2}) async {
  final f = textFinder(text);
  if (!await waitFor(f, seconds: 10)) throw StateError('no "$text" on screen');
  await t.ensureVisible(f.first);
  await t.tap(f.first, warnIfMissed: false);
  await wait(after);
}

Finder fieldWithHint(String hint) => find.byWidgetPredicate(
  (w) => w is TextField && (w.decoration?.hintText == hint || w.decoration?.labelText == hint),
);

void main() {
  binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('app tour against the real backend', (tester) async {
    t = tester;
    (await SharedPreferences.getInstance()).clear();
    app.main();
    await wait(6);
    await binding.convertFlutterSurfaceToImage();
    await wait(1);
    await shot('start');

    await step('skip onboarding', () async {
      if (find.text('Skip').evaluate().isNotEmpty) await tapText('Skip', after: 3);
    });

    await step('open login', () async {
      if (fieldWithHint('98765 43210').evaluate().isEmpty) {
        for (final label in ['Log in', 'Login', 'Sign in', 'Continue', 'Get started', 'Account']) {
          if (textFinder(label).evaluate().isNotEmpty) {
            await tapText(label, after: 3);
            if (fieldWithHint('98765 43210').evaluate().isNotEmpty) break;
          }
        }
      }
    });

    final phone = '98119${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}'.substring(0, 10);
    await step('request code for $phone', () async {
      final f = fieldWithHint('98765 43210');
      if (!await waitFor(f)) throw StateError('no phone field');
      await t.enterText(f, phone);
      await wait(0.5);
      await tapText('Get OTP', after: 4);
    });

    await step('verify code', () async {
      final hint = textFinder('your code is');
      if (!await waitFor(hint)) throw StateError('no test code shown');
      final shown = (hint.evaluate().first.widget as Text).data ?? '';
      final code = RegExp(r'(\d{4,8})').firstMatch(shown)!.group(1)!;
      await t.enterText(fieldWithHint('••••••'), code);
      final name = fieldWithHint('Your name (new customers)');
      if (name.evaluate().isNotEmpty) await t.enterText(name, 'QA Customer');
      await wait(0.5);
      await tapText('Verify & continue', after: 6);
    });

    for (final tab in ['Store', 'Market', 'Repair', 'Sell', 'Account']) {
      await step('tab $tab', () async {
        await tapText(tab, after: 5);
      });
    }

    debugPrint('QA DONE failures=${failures.length}');
    for (final f in failures) {
      debugPrint('QA FAILURE $f');
    }
  });
}
