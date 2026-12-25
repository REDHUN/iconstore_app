import 'package:flutter/material.dart';

import '../../../core/colors/legacy_colors.dart';

/// Drag handle bar shown at the top of iCON modal bottom sheets.
class RepairSheetHandle extends StatelessWidget {
  const RepairSheetHandle({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 38,
      height: 4,
      decoration: BoxDecoration(
        color: LegacyColors.border,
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
      decoration: const BoxDecoration(
        color: LegacyColors.background,
        border: Border(bottom: BorderSide(color: LegacyColors.divider)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Step $step of $totalSteps · $label',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: LegacyColors.textPrimary,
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
                  const Positioned.fill(
                    child: ColoredBox(color: LegacyColors.fill),
                  ),
                  FractionallySizedBox(
                    widthFactor: progress,
                    child: Container(
                      decoration: BoxDecoration(
                        color: LegacyColors.primary,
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

/// Bordered summary box showing pre-selected Service and/or Brand with Change action.
class RepairSelectionSummaryCard extends StatelessWidget {
  final String? serviceLabel;
  final VoidCallback? onChangeService;
  final String? brandLabel;
  final VoidCallback? onChangeBrand;

  const RepairSelectionSummaryCard({
    super.key,
    this.serviceLabel,
    this.onChangeService,
    this.brandLabel,
    this.onChangeBrand,
  });

  Widget _row(String prefix, String value, VoidCallback? onTap) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Text(
            '$prefix: ',
            style: const TextStyle(
              fontSize: 14,
              color: LegacyColors.textSecondary,
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: LegacyColors.textPrimary,
              ),
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 8),
            const Text(
              'Change',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: LegacyColors.primary,
              ),
            ),
            const SizedBox(width: 2),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: LegacyColors.primary,
            ),
          ],
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[
      if (serviceLabel != null && serviceLabel!.isNotEmpty)
        _row('Service', serviceLabel!, onChangeService),
      if (brandLabel != null && brandLabel!.isNotEmpty)
        _row('Brand', brandLabel!, onChangeBrand),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: LegacyColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LegacyColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: LegacyColors.divider),
            rows[i],
          ],
        ],
      ),
    );
  }
}
