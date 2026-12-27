import 'package:flutter/material.dart';

import '../../../theme/theme.dart';

/// Drag handle bar shown at the top of iCON modal bottom sheets.
class RepairSheetHandle extends StatelessWidget {
  const RepairSheetHandle({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 38,
      height: 4,
      decoration: BoxDecoration(
        color: context.colors.borderHairline,
        borderRadius: BorderRadius.circular(999),
      ),
    ),
  );
}

/// Compact step progress strip (e.g. "Step 1 of 3 · Your Device") styled in iCON palette.
class RepairStepProgress extends StatelessWidget {
  final int step;
  final int totalSteps;
  final String label;

  const RepairStepProgress({
    super.key,
    required this.step,
    this.totalSteps = 3,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (step / totalSteps).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
      decoration: BoxDecoration(
        color: context.colors.pageGround,
        border: Border(
          bottom: BorderSide(color: context.colors.borderHairline),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Step $step of $totalSteps · $label',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.colors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 112,
            height: 6,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ColoredBox(color: context.colors.surfaceMuted),
                  ),
                  FractionallySizedBox(
                    widthFactor: progress,
                    child: Container(
                      decoration: BoxDecoration(
                        color: context.colors.actionPrimary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
