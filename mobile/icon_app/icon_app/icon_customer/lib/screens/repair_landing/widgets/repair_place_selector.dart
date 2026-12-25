import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/colors/legacy_colors.dart';

/// Step 3 place cards (Doorstep vs Store), How it works explainer, and sticky summary CTA bar.
class RepairPlaceSelector extends StatelessWidget {
  final String mode;
  final ValueChanged<String> onSelectMode;

  const RepairPlaceSelector({
    super.key,
    required this.mode,
    required this.onSelectMode,
  });

  Widget _placeCard({
    required String value,
    required IconData icon,
    required String title,
    required String subtitle,
    required String tag,
  }) {
    final on = mode == value;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: on,
      label: '$title. $subtitle',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: on ? LegacyColors.primarySoft : LegacyColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: on ? LegacyColors.primary : LegacyColors.border,
            width: on ? 1.8 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              AppHaptics.tap();
              onSelectMode(value);
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: on ? LegacyColors.primary : LegacyColors.fill,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          icon,
                          size: 19,
                          color: on
                              ? LegacyColors.accent
                              : LegacyColors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: on ? LegacyColors.primary : LegacyColors.white,
                          border: Border.all(
                            color: on
                                ? LegacyColors.primary
                                : LegacyColors.border,
                            width: 1.5,
                          ),
                        ),
                        child: on
                            ? const Icon(
                                Icons.check_rounded,
                                size: 13,
                                color: LegacyColors.accent,
                              )
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      color: LegacyColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      color: LegacyColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: on ? LegacyColors.white : LegacyColors.fill,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      tag,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: on
                            ? LegacyColors.primary
                            : LegacyColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: _placeCard(
            value: 'doorstep',
            icon: Icons.home_outlined,
            title: 'At my doorstep',
            subtitle: 'Technician comes to you',
            tag: '45–60 min · Live fix',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _placeCard(
            value: 'store',
            icon: Icons.storefront_outlined,
            title: 'At an iCON store',
            subtitle: 'Walk in at a set time',
            tag: 'Zero queue · Express',
          ),
        ),
      ],
    ),
  );
}

class HowRepairWorksCard extends StatelessWidget {
  const HowRepairWorksCard({super.key});

  static const _steps = [
    ('Get an upfront price', 'Parts and labour included, no surprises.'),
    ('Pick a time slot', 'A technician comes to you, or visit a store.'),
    ('Pay once it works', 'Check your phone, then pay. Warranty included.'),
  ];

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: LegacyColors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: LegacyColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'How it works',
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < _steps.length; i++) ...[
          if (i > 0) const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: LegacyColors.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${i + 1}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: LegacyColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _steps[i].$1,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: LegacyColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _steps[i].$2,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        color: LegacyColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    ),
  );
}

class RepairSummaryBar extends StatelessWidget {
  final int issueCount;
  final String? modelDisplayName;
  final String mode;
  final bool ready;
  final String missingLabel;
  final VoidCallback onPressed;

  const RepairSummaryBar({
    super.key,
    required this.issueCount,
    required this.modelDisplayName,
    required this.mode,
    required this.ready,
    required this.missingLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final chosen = [
      if (issueCount > 0) issueCount == 1 ? '1 repair' : '$issueCount repairs',
      ?modelDisplayName,
    ].join(' · ');
    final place = mode == 'store' ? 'At an iCON store' : 'At your doorstep';

    return BottomAction(
      background: LegacyColors.white,
      borderColor: LegacyColors.border,
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  chosen.isEmpty ? 'No repairs picked yet' : chosen,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: LegacyColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  ready ? '$place · Pay after repair' : missingLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: ready ? FontWeight.w400 : FontWeight.w600,
                    color: ready
                        ? LegacyColors.textSecondary
                        : LegacyColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: ready
                  ? LegacyColors.primary
                  : LegacyColors.accentSoft,
              foregroundColor: ready
                  ? LegacyColors.white
                  : LegacyColors.primary,
              elevation: 0,
              minimumSize: const Size(0, 52),
              padding: const EdgeInsets.symmetric(horizontal: 20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('See prices'),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward, size: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
