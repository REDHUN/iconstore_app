import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../theme/theme.dart';

/// Step 3 place cards (Doorstep vs Store), How it works explainer, and sticky summary CTA bar.
class RepairPlaceSelector extends StatelessWidget {
  final String mode;
  final ValueChanged<String> onSelectMode;

  const RepairPlaceSelector({
    super.key,
    required this.mode,
    required this.onSelectMode,
  });

  Widget _placeCard(
    BuildContext context, {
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
          color: on ? context.colors.surfaceSelected : context.colors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: on ? context.colors.mainInk : context.colors.borderHairline,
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
                          color: on
                              ? context.colors.actionPrimary
                              : context.colors.surfaceMuted,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          icon,
                          size: 19,
                          color: on
                              ? context.colors.markOn(
                                  context.colors.actionPrimary,
                                )
                              : context.colors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: on
                              ? context.colors.actionPrimary
                              : context.colors.surface,
                          border: Border.all(
                            color: on
                                ? context.colors.mainInk
                                : context.colors.borderHairline,
                            width: 1.5,
                          ),
                        ),
                        child: on
                            ? Icon(
                                Icons.check_rounded,
                                size: 13,
                                color: context.colors.markOn(
                                  context.colors.actionPrimary,
                                ),
                              )
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      color: context.colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: on
                          ? context.colors.surface
                          : context.colors.surfaceMuted,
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
                            ? context.colors.mainInk
                            : context.colors.textSecondary,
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
            context,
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
            context,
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
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: context.colors.borderHairline),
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
                decoration: BoxDecoration(
                  color: context.colors.accentWash,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${i + 1}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: context.colors.mainInk,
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
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _steps[i].$2,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        color: context.colors.textSecondary,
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
      background: context.colors.surface,
      borderColor: context.colors.borderHairline,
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
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: context.colors.textPrimary,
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
                        ? context.colors.textSecondary
                        : context.colors.mainInk,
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
                  ? context.colors.actionPrimary
                  : context.colors.accentWash,
              foregroundColor: ready
                  ? context.colors.onActionPrimary
                  : context.colors.mainInk,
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
