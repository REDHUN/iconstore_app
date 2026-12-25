import 'package:flutter/material.dart';

import '../../../core/colors/legacy_colors.dart';

/// Numbered step section title with animated check badge when satisfied.
class RepairStepHeader extends StatelessWidget {
  final Key? stepKey;
  final int number;
  final String title;
  final String? hint;
  final bool done;
  final Widget? trailing;

  const RepairStepHeader({
    super.key,
    this.stepKey,
    required this.number,
    required this.title,
    this.hint,
    this.done = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) => Column(
    key: stepKey,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: done ? LegacyColors.accent : LegacyColors.primary,
              shape: BoxShape.circle,
            ),
            child: done
                ? const Icon(Icons.check, size: 15, color: LegacyColors.primary)
                : Text(
                    '$number',
                    style: const TextStyle(
                      color: LegacyColors.accent,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: LegacyColors.textPrimary,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
      if (hint != null)
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 36),
          child: Text(
            hint!,
            style: const TextStyle(
              fontSize: 13,
              color: LegacyColors.textSecondary,
            ),
          ),
        ),
    ],
  );
}
