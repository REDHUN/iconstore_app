import 'dart:ui' show CheckedState, Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/common.dart';
import 'package:icon_customer/screens/sell_questions/sell_questions_screen.dart';
import 'package:icon_customer/screens/sell_variant/sell_variant_screen.dart';

import '../../support/components.dart';
import '../../support/sell.dart';

/// The end of step 2 and step 3: the storage and the questions.
void main() {
  setUpAll(loadAppFonts);

  const help = 'Settings \u203a General \u203a About';

  SemanticsFlags flags(WidgetTester tester, String label) =>
      tester.getSemantics(find.bySemanticsLabel(label)).flagsCollection;

  Widget questions(FakeSell sell) => SellQuestionsScreen(
    model: sell.model,
    variant: Map<String, dynamic>.from(
      (sell.model['variants'] as List).first as Map,
    ),
  );

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.bySemanticsLabel(label));
    await settleSell(tester);
  }

  group('the storage', () {
    const first = '128 GB, get up to ₹30,000';
    const second = '256 GB, get up to ₹34,000';

    testWidgets('an iPhone says where its storage is written, another phone '
        'does not', (tester) async {
      for (final (brand, name, there) in [
        ({'name': 'Apple'}, 'Apple iPhone 15', true),
        ({'name': 'Samsung'}, 'Samsung Galaxy S24', false),
        // A server that sends no brand: the name says it.
        (null, 'Apple iPhone 15', true),
        (null, 'OnePlus 13', false),
      ]) {
        final sell = FakeSell();
        sell.model = {...sell.model, 'brand': brand, 'display_name': name};
        await pumpSell(tester, const SellVariantScreen(modelId: 3), sell: sell);
        expect(find.text('Storage'), findsOneWidget);
        expect(
          find.text(help),
          there ? findsOneWidget : findsNothing,
          reason: name,
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('the one that is chosen is the one the page goes on with', (
      tester,
    ) async {
      final sell = FakeSell();
      await pumpSell(tester, const SellVariantScreen(modelId: 3), sell: sell);
      expect(find.bySemanticsLabel('Step 2 of 4, Model'), findsOneWidget);
      expect(flags(tester, first).isSelected, Tristate.isTrue);
      expect(flags(tester, second).isSelected, Tristate.isFalse);
      expect(find.text('Continue with 128 GB'), findsOneWidget);

      await tap(tester, second);
      expect(flags(tester, second).isSelected, Tristate.isTrue);
      await tester.tap(find.text('Continue with 256 GB'));
      await settleSell(tester);
      expect(find.text('iPhone 15 \u00b7 256 GB'), findsOneWidget);
    });

    testWidgets('"Change model" goes back', (tester) async {
      await pumpSell(tester, const SellVariantScreen(modelId: 3), opened: true);
      await tap(tester, 'Change model');
      expect(find.text('First page'), findsOneWidget);
    });

    testWidgets('a failure can be tried again', (tester) async {
      final sell = FakeSell()..error = 'No connection.';
      await pumpSell(tester, const SellVariantScreen(modelId: 3), sell: sell);
      sell.error = null;
      tester.widget<ErrorView>(find.byType(ErrorView)).onRetry();
      await settleSell(tester);
      expect(find.text('Apple iPhone 15'), findsOneWidget);
    });
  });

  group('the questions', () {
    testWidgets('nothing is chosen beforehand, and the button counts down to '
        'the price', (tester) async {
      final sell = FakeSell();
      await pumpSell(tester, questions(sell), sell: sell);
      for (final answer in ['Yes', 'No', 'Below 3 months', 'Older']) {
        expect(flags(tester, answer).isSelected, Tristate.isFalse);
      }
      for (final part in ['Speaker', 'Camera']) {
        expect(flags(tester, part).isChecked, CheckedState.isFalse);
      }
      expect(find.text('0 of 2'), findsOneWidget);
      expect(find.bySemanticsLabel('0 of 2 answered'), findsOneWidget);

      // Before the last answer the button does nothing.
      await tester.tap(find.text('Answer 2 more to see your price'));
      await tap(tester, 'Yes');
      await tester.tap(find.text('Answer 1 more to see your price'));
      await settleSell(tester);
      expect(sell.priced, isEmpty);

      await tap(tester, 'Older');
      expect(find.text('2 of 2'), findsOneWidget);
      await tester.tap(find.text('Get my price'));
      await settleSell(tester);
      expect(sell.priced.single.$1, 31);
      expect(sell.priced.single.$2, unorderedEquals([10, 22]));
      expect(find.text('Your price'), findsOneWidget);
    });

    testWidgets('one answer of several can be changed, and several can be '
        'chosen together', (tester) async {
      final sell = FakeSell();
      await pumpSell(tester, questions(sell), sell: sell);
      await tap(tester, 'Yes');
      await tap(tester, 'No');
      expect(flags(tester, 'Yes').isSelected, Tristate.isFalse);
      expect(flags(tester, 'No').isSelected, Tristate.isTrue);
      await tap(tester, '3-6 months');
      await tap(tester, 'Speaker');
      await tap(tester, 'Charging port');
      await tap(tester, 'Camera');
      await tap(tester, 'Speaker');
      expect(flags(tester, 'Speaker').isChecked, CheckedState.isFalse);
      expect(flags(tester, 'Camera').isChecked, CheckedState.isTrue);
      await tester.tap(find.text('Get my price'));
      await settleSell(tester);
      expect(sell.priced.single.$2, unorderedEquals([11, 21, 32, 31]));
    });

    testWidgets('answers are large enough for a finger', (tester) async {
      final sell = FakeSell();
      await pumpSell(tester, questions(sell), sell: sell);
      Size size(String label) =>
          tester.getSize(find.bySemanticsLabel(label).first);
      expect(size('Yes').height, greaterThanOrEqualTo(48));
      expect(size('Older').height, greaterThanOrEqualTo(50));
      expect(size('Speaker').height, greaterThanOrEqualTo(60));
      // Two to a row.
      expect(
        tester.getTopLeft(find.bySemanticsLabel('Speaker')).dy,
        tester.getTopLeft(find.bySemanticsLabel('Camera')).dy,
      );
    });

    testWidgets('the phone is at the end of the step, and left out before a '
        'letter of it would be cut', (tester) async {
      final sell = FakeSell();
      const about = 'iPhone 15 \u00b7 128 GB';
      await pumpSell(tester, questions(sell), sell: sell);
      expect(find.text(about), findsOneWidget);
      expect(
        tester.getCenter(find.text(about)).dy,
        closeTo(
          tester.getCenter(find.bySemanticsLabel('Step 3 of 4, Condition')).dy,
          1,
        ),
      );
      await tester.pumpWidget(const SizedBox());

      sell.model = {
        ...sell.model,
        'display_name': 'Samsung Galaxy Z Fold6 Ultra Special Edition',
      };
      await pumpSell(tester, questions(sell), sell: sell);
      expect(find.textContaining('Galaxy'), findsNothing);
      expect(find.bySemanticsLabel('Step 3 of 4, Condition'), findsOneWidget);
    });

    testWidgets('a failure can be tried again', (tester) async {
      final sell = FakeSell()..error = 'No connection.';
      await pumpSell(tester, questions(sell), sell: sell);
      sell.error = null;
      tester.widget<ErrorView>(find.byType(ErrorView)).onRetry();
      await settleSell(tester);
      expect(find.text('How old is it?'), findsOneWidget);
    });
  });

  testWidgets('nothing is cut on small, large and turned phones', (
    tester,
  ) async {
    const name = 'Samsung Galaxy Z Fold6 Ultra Special Edition Enterprise';
    const answer = 'Heavy scratches that can be felt with a finger, and marks';
    final sell = FakeSell()
      ..questions = [
        question(
          1,
          'Can you make and receive calls with both SIM cards?',
          ['Yes', 'No'],
          help: 'Check it with a SIM card of another network.',
        ),
        question(2, 'How does the body look?', [answer, 'Good']),
        question(3, 'What is wrong with it?', [
          'Face ID or fingerprint recognition',
          'Speaker',
          'Camera',
        ], type: 'multi'),
      ];
    sell.model = {
      ...sell.model,
      'display_name': name,
      'variants': [
        for (final (i, size) in ['256 GB', '512 GB', '1 TB'].indexed)
          {
            'id': i,
            'name': '12 GB / $size',
            'storage': size,
            'ram': '12 GB',
            'max_price': 118000,
          },
      ],
    };
    for (final (size, scale) in [
      (const Size(320, 640), 1.0),
      (const Size(360, 640), 2.0),
      (const Size(915, 412), 1.0),
    ]) {
      for (final page in [
        const SellVariantScreen(modelId: 3),
        questions(sell),
      ]) {
        await pumpSell(tester, page, sell: sell, size: size, text: scale);
        final list = find.byType(Scrollable).first;
        for (var i = 0; i < 14; i++) {
          expectNoOverflow(tester);
          for (final words in tester.renderObjectList<RenderParagraph>(
            find.descendant(of: list, matching: find.byType(RichText)),
          )) {
            expect(words.didExceedMaxLines, isFalse, reason: '$size $scale');
          }
          await tester.drag(list, const Offset(0, -200));
          await tester.pump();
        }
        await tester.pumpWidget(const SizedBox());
      }
    }
  });
}
