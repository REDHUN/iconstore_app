import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../theme/theme.dart';
import 'repair_card.dart';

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
  Widget build(BuildContext context) => RepairCard(
    padding: AppRepair.howPad,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('How it works', style: AppRepair.howTitle(context.text)),
        ),
        const SizedBox(height: AppRepair.howGap),
        for (final (i, step) in _steps.indexed)
          _step(context, i, step, last: i == _steps.length - 1),
      ],
    ),
  );

  Widget _step(
    BuildContext context,
    int i,
    (String, String) step, {
    required bool last,
  }) {
    final colors = context.colors;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppRepair.stepGround(colors),
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(
                  dimension: AppRepair.step,
                  child: Center(
                    child: MediaQuery.withNoTextScaling(
                      child: Text(
                        '${i + 1}',
                        style: AppRepair.number(
                          context.text,
                          AppRepair.stepNumber(colors),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (!last)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppRepair.stepLineGap,
                    ),
                    child: ColoredBox(
                      color: AppRepair.stepLine(colors),
                      child: const SizedBox(width: AppSize.hairline),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppRepair.stepGap),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : AppRepair.stepFoot),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(step.$1, style: AppRepair.stepTitle(context.text)),
                  const SizedBox(height: AppRepair.stepTextTop),
                  Text(step.$2, style: AppRepair.stepText(context.text)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
