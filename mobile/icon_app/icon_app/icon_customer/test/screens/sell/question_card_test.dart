import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/screens/sell_questions/widgets/sell_question_card.dart';
import 'package:icon_customer/screens/sell_start/widgets/sell_radio.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/components.dart';

import '../../support/components.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<List<int>> ask(
    WidgetTester tester,
    List<String> answers, {
    double width = 360,
    double textScale = 1,
  }) async {
    final picked = <int>[];
    await pumpComponent(
      tester,
      SellQuestionCard(
        question: {
          'id': 4,
          'question': 'Is the device under brand warranty?',
          'help': 'A valid bill is needed to claim warranty.',
          'type': 'single',
          'options': [
            for (final (i, name) in answers.indexed)
              {'id': i + 7, 'name': name},
          ],
        },
        selectedSingleId: null,
        selectedMultiIds: const {},
        onSelect: (_, _, option) => picked.add(option),
      ),
      width: width,
      textScale: textScale,
    );
    expectNoOverflow(tester);
    return picked;
  }

  /// How large [words] are drawn, against the size their style asks for.
  double drawn(WidgetTester tester, String words) {
    final finder = find.text(words);
    return tester.getRect(finder).height / tester.getSize(finder).height;
  }

  testWidgets('Yes and No stand beside each other, at full size', (
    tester,
  ) async {
    for (final scale in [1.0, 1.6]) {
      await ask(tester, ['Yes', 'No'], textScale: scale);
      final yes = tester.getRect(find.bySemanticsLabel('Yes'));
      final no = tester.getRect(find.bySemanticsLabel('No'));
      expect(yes.top, no.top);
      expect(yes.right, lessThan(no.left));
      expect(yes.height, greaterThanOrEqualTo(AppSize.minTap));
      expect(find.byType(SellRadio), findsNothing);
      expect(drawn(tester, 'Yes'), closeTo(1, 0.01));
    }
  });

  testWidgets('a long answer gets a row of its own and can be picked', (
    tester,
  ) async {
    const long = 'Yes, valid bill available';
    for (final (width, scale) in [(412.0, 1.0), (360.0, 1.6)]) {
      final picked = await ask(
        tester,
        [long, 'No'],
        width: width,
        textScale: scale,
      );
      expect(find.byType(SellRadio), findsNWidgets(2));
      expect(
        tester.getRect(find.bySemanticsLabel('No')).top,
        greaterThanOrEqualTo(
          tester.getRect(find.bySemanticsLabel(long)).bottom,
        ),
      );
      expect(drawn(tester, long), closeTo(1, 0.01));
      await tester.tap(find.text(long));
      await tester.tap(find.text('No'));
      expect(picked, [7, 8]);
    }
  });

  testWidgets('the main button keeps the end of its label in large type', (
    tester,
  ) async {
    for (final scale in [1.0, 1.6]) {
      await pumpComponent(
        tester,
        PrimaryButton(
          label: 'Continue with 128 GB',
          icon: Icons.arrow_forward_rounded,
          iconTrailing: true,
          onPressed: () {},
        ),
        width: 360,
        textScale: scale,
      );
      expectNoOverflow(tester);
      final words = tester.getRect(find.text('Continue with 128 GB'));
      final button = tester.getRect(find.byType(PrimaryButton));
      expect(words.left, greaterThan(button.left));
      expect(words.right, lessThan(tester.getRect(find.byType(Icon)).left));
      final paragraph = tester.renderObject<RenderBox>(
        find.text('Continue with 128 GB'),
      );
      // Laid out whole, on one line, before it is made to fit.
      expect(
        paragraph.size.width,
        closeTo(paragraph.getMaxIntrinsicWidth(double.infinity), 1),
      );
      expect(button.height, AppSize.button);
    }
  });
}
