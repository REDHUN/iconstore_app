import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// One condition question, as a row.
///
/// Two short answers — which is nearly all of them — sit as a Yes/No switcher
/// on the right of the question, so six questions fit on one screen and the
/// seller can see how much is left to do. More than two, a question that takes
/// several answers at once, or an answer too long for the switcher falls back
/// to a list underneath: the words come from Odoo, and "Yes, valid bill
/// available" in a segment of 60 dp was shrunk until nobody could read it.
///
/// Nothing is selected until the seller selects it. A default answer on a
/// questionnaire that sets the price is a guess made on their behalf.
/// ─────────────────────────────────────────────────────────────────────────────
class SellQuestionCard extends StatelessWidget {
  final Map<String, dynamic> question;
  final int? selectedSingleId;
  final Set<int> selectedMultiIds;
  final void Function(bool single, int questionId, int optionId) onSelect;

  /// Wide enough for "Yes" and "No" at a large text setting, and fixed so every
  /// question's switcher lines up down the card.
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

    final prompt = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(asked, style: text.label),
        if (hasHelp) Text('$help', style: text.caption),
      ],
    );

    bool chosen(Map<String, dynamic> o) => single
        ? selectedSingleId == o['id']
        : selectedMultiIds.contains(o['id']);

    void pick(Map<String, dynamic> o) {
      AppHaptics.tap();
      onSelect(single, qId, o['id'] as int);
    }

    if (single &&
        options.length == 2 &&
        SegmentedSwitcher.fits(
          context,
          labels: [for (final o in options) '${o['name']}'],
          width: _switcher,
        )) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: prompt),
            const SizedBox(width: AppSpacing.s12),
            SizedBox(
              width: _switcher,
              child: SegmentedSwitcher(
                semanticGroupLabel: asked,
                selectedIndex: options.indexWhere(chosen),
                onChanged: (i) => pick(options[i]),
                items: [
                  for (final o in options) SegmentItem(label: '${o['name']}'),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          prompt,
          const SizedBox(height: AppSpacing.s12),
          for (final o in options)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s8),
              child: single
                  ? RadioCard(
                      title: '${o['name']}',
                      selected: chosen(o),
                      onTap: () => pick(o),
                    )
                  : CheckRow(
                      title: '${o['name']}',
                      checked: chosen(o),
                      onTap: () => pick(o),
                    ),
            ),
        ],
      ),
    );
  }
}
