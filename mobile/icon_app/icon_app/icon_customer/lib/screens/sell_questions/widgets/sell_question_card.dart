import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../../ui/components/fit_labels.dart';
import '../../repair_landing/widgets/repair_card.dart';
import '../../sell_start/widgets/sell_radio.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// One condition question, on a card.
///
/// Two short answers — which is nearly all of them — are two buttons at the right
/// of the question, so the seller can see how much is left to do. More than two, or
/// an answer too long for a button, is a list underneath: the words come from Odoo,
/// and "Yes, valid bill available" in a button of 58 could not be read. A question
/// that takes several answers at once has tiles.
///
/// Nothing is chosen until the seller chooses it. A default answer on a
/// questionnaire that sets the price is a guess made on their behalf.
/// ─────────────────────────────────────────────────────────────────────────────
class SellQuestionCard extends StatelessWidget {
  final Map<String, dynamic> question;
  final int? selectedSingleId;
  final Set<int> selectedMultiIds;
  final void Function(bool single, int questionId, int optionId) onSelect;

  /// The room of the two buttons, for the question whether the answers fit them.
  static const _switcher = AppSize.actionWide * 0.75;

  const SellQuestionCard({
    super.key,
    required this.question,
    required this.selectedSingleId,
    required this.selectedMultiIds,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final single = question['type'] == 'single';
    final qId = question['id'] as int;
    final asked = '${question['question']}';
    final help = question['help'];
    final hasHelp = help != null && help != false && '$help'.isNotEmpty;
    final options = [
      for (final o in (question['options'] as List?) ?? const [])
        Map<String, dynamic>.from(o as Map),
    ];
    final answers = [
      for (final o in options)
        _Answer(
          words: '${o['name']}',
          chosen: single
              ? selectedSingleId == o['id']
              : selectedMultiIds.contains(o['id']),
          onTap: () {
            AppHaptics.tap();
            onSelect(single, qId, o['id'] as int);
          },
        ),
    ];

    final short =
        single &&
        options.length == 2 &&
        SegmentedSwitcher.fits(
          context,
          labels: [for (final a in answers) a.words],
          width: _switcher,
        );

    final prompt = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(asked, style: AppSell.question(text)),
        if (hasHelp) ...[
          const SizedBox(height: AppSell.questionHelpTop),
          LayoutBuilder(
            builder: (context, box) {
              final style = AppSell.questionHelp(text);
              return SizedBox(
                // Beside the buttons, lines of about the same length.
                width: short
                    ? evenWidth(
                        context,
                        '$help',
                        style,
                        width: box.maxWidth,
                      ).ceilToDouble().clamp(0, box.maxWidth)
                    : null,
                child: Text('$help', style: style),
              );
            },
          ),
        ],
      ],
    );

    return RepairCard(
      radius: AppSell.cardR,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: short
            ? _short(context, prompt, answers)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSell.questionLeft,
                      AppSell.questionTop,
                      AppSell.questionRight,
                      0,
                    ),
                    child: prompt,
                  ),
                  single ? _rows(context, answers) : _tiles(context, answers),
                ],
              ),
      ),
    );
  }

  Widget _short(BuildContext context, Widget prompt, List<_Answer> answers) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSell.questionLeft,
          AppSell.questionTop,
          AppSell.questionRight,
          AppSell.questionTop,
        ),
        child: Row(
          children: [
            Expanded(child: prompt),
            const SizedBox(width: AppSell.shortAnswerStart),
            for (final (i, answer) in answers.indexed) ...[
              if (i > 0) const SizedBox(width: AppSell.shortAnswerGap),
              answer.semantics(
                one: true,
                AppPressable(
                  onTap: answer.onTap,
                  child: AnimatedContainer(
                    duration: AppMotion.of(context, AppMotion.press),
                    constraints: BoxConstraints(
                      minWidth: AppSell.shortAnswer.width,
                      minHeight: AppSell.shortAnswer.height,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSell.shortAnswerSide,
                    ),
                    decoration: BoxDecoration(
                      color: answer.ground(context),
                      borderRadius: AppSell.shortAnswerR,
                    ),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text(
                        answer.words,
                        maxLines: 1,
                        style: AppSell.shortAnswerWords(
                          context.text,
                          answer.ink(context),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );

  Widget _rows(BuildContext context, List<_Answer> answers) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSell.answerSide,
      AppSell.answersTop,
      AppSell.answerSide,
      AppSell.answersFoot,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final answer in answers)
          answer.semantics(
            one: true,
            AppPressable(
              onTap: answer.onTap,
              child: AnimatedContainer(
                duration: AppMotion.of(context, AppMotion.press),
                constraints: const BoxConstraints(minHeight: AppSell.answer),
                padding: AppSell.answerPad,
                decoration: BoxDecoration(
                  color: answer.chosen
                      ? AppSell.pale(context.colors)
                      : AppSell.pale(context.colors).withValues(alpha: 0),
                  borderRadius: AppSell.answerR,
                ),
                child: Row(
                  children: [
                    SellRadio(chosen: answer.chosen),
                    const SizedBox(width: AppSell.answerGap),
                    Expanded(
                      child: Text(
                        answer.words,
                        style: AppSell.answerWords(
                          context.text,
                          chosen: answer.chosen,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _tiles(BuildContext context, List<_Answer> answers) {
    final style = AppSell.tileWords(context.text, AppMarket.ink(context.text));
    final scale =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) /
        style.fontSize!;
    final columns = scale > AppSell.roomyScale ? 1 : 2;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSell.tilesSide,
        AppSell.tilesTop,
        AppSell.tilesSide,
        AppSell.tilesFoot,
      ),
      child: Column(
        spacing: AppSell.tileGap,
        children: [
          for (var from = 0; from < answers.length; from += columns)
            // Two side by side are as high as each other.
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSell.tileGap,
                children: [
                  for (var i = from; i < from + columns; i++)
                    Expanded(
                      child: i < answers.length
                          ? _tile(context, answers[i])
                          : const SizedBox(),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, _Answer answer) => answer.semantics(
    one: false,
    AppPressable(
      onTap: answer.onTap,
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.press),
        constraints: const BoxConstraints(minHeight: AppSell.tile),
        padding: AppSell.tilePad,
        decoration: BoxDecoration(
          color: answer.ground(context),
          borderRadius: AppSell.tileR,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                answer.words,
                style: AppSell.tileWords(context.text, answer.ink(context)),
              ),
            ),
            if (answer.chosen) ...[
              const SizedBox(width: AppSell.tileTickGap),
              AppIcon(
                AppGlyph.check,
                size: AppSell.tileTick,
                color: answer.ink(context),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// An answer, and what it says and wears whichever way it is drawn.
class _Answer {
  final String words;
  final bool chosen;
  final VoidCallback onTap;

  const _Answer({
    required this.words,
    required this.chosen,
    required this.onTap,
  });

  Color ground(BuildContext context) =>
      chosen ? context.market.fill : AppSell.pale(context.colors);
  Color ink(BuildContext context) =>
      chosen ? context.market.onFill : AppMarket.ink(context.text);

  /// [one] of several, or one that may be chosen beside others.
  Widget semantics(Widget child, {required bool one}) => Semantics(
    label: words,
    inMutuallyExclusiveGroup: one ? true : null,
    selected: one ? chosen : null,
    checked: one ? null : chosen,
    button: one ? true : null,
    onTap: onTap,
    excludeSemantics: true,
    child: child,
  );
}
