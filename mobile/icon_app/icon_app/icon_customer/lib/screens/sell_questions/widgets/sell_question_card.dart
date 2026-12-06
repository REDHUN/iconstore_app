import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/colors/app_colors.dart';

/// Card presenting one single-choice or multi-choice condition question.
class SellQuestionCard extends StatelessWidget {
  final Map<String, dynamic> question;
  final int? selectedSingleId;
  final Set<int> selectedMultiIds;
  final void Function(bool single, int questionId, int optionId) onSelect;

  const SellQuestionCard({
    super.key,
    required this.question,
    required this.selectedSingleId,
    required this.selectedMultiIds,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final single = question['type'] == 'single';
    final qId = question['id'] as int;
    final help = question['help'];
    final options = (question['options'] as List?) ?? const [];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${question['question']}',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            if (help != null && help != false && '$help'.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  '$help',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
            const SizedBox(height: 10),
            for (final o in options)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SelectTile(
                  title: '${o['name']}',
                  selected: single
                      ? selectedSingleId == o['id']
                      : selectedMultiIds.contains(o['id']),
                  trailing: single
                      ? Icon(
                          selectedSingleId == o['id']
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          color: selectedSingleId == o['id']
                              ? AppColors.primary
                              : AppColors.textDisabled,
                        )
                      : CheckBoxMark(selectedMultiIds.contains(o['id'])),
                  onTap: () => onSelect(single, qId, o['id'] as int),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
