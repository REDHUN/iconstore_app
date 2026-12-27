import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../repair_landing/widgets/repair_issue_visual.dart';
import '../../repair_landing/widgets/repair_step_progress.dart';

/// Selectable repair service card matching iCON palette with issue image, pricing & warranty bar.
class RepairPriceTile extends StatelessWidget {
  final Map<String, dynamic> item;
  final bool selected;
  final VoidCallback onTap;

  const RepairPriceTile({
    super.key,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  void _showInfo(
    BuildContext context,
    Map<String, dynamic> issue,
    String meta,
  ) {
    final desc = '${issue['description'] ?? ''}'.trim();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const RepairSheetHandle(),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: context.colors.surfaceMuted,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: RepairIssueVisual(issue: issue, size: 36),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${issue['name']}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: context.colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              if (desc.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  desc,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: context.colors.textSecondary,
                  ),
                ),
              ],
              if (meta.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: context.colors.surfaceSelected,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    meta,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: context.colors.mainInk,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final issue = Map<String, dynamic>.from((item['issue'] as Map?) ?? item);
    final warranty =
        (item['warranty_months'] ?? issue['warranty_months'] ?? 0) as int;
    final duration = '${item['duration'] ?? ''}'.trim();
    final quality = '${item['part_quality'] ?? ''}'.trim();
    final meta = [
      if (quality.isNotEmpty) quality,
      if (warranty > 0) '$warranty-month warranty',
      if (duration.isNotEmpty) duration,
    ].join(' · ');

    final compare = (item['compare_price'] ?? 0) as num;
    final price = (item['price'] ?? 0) as num;
    final hasFixedPrice = price > 0;
    final discountPct = (hasFixedPrice && compare > price)
        ? (((compare - price) / compare) * 100).round()
        : 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: context.colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected
                ? context.colors.mainInk
                : context.colors.borderHairline,
            width: selected ? 1.8 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            AppHaptics.tap();
            onTap();
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 13, 12, 13),
                child: Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: context.colors.surfaceMuted,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: RepairIssueVisual(
                          issue: issue,
                          size: 42,
                          iconSize: 24,
                          radius: 10,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  '${issue['name']}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: context.colors.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              GestureDetector(
                                onTap: () => _showInfo(context, issue, meta),
                                child: Padding(
                                  padding: const EdgeInsets.all(2),
                                  child: Icon(
                                    Icons.info_outline_rounded,
                                    size: 16,
                                    color: context.colors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          if (hasFixedPrice)
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'from ${inr(price)}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: context.colors.textPrimary,
                                  ),
                                ),
                                if (compare > price)
                                  Text(
                                    inr(compare),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: context.colors.textSecondary,
                                      decoration: TextDecoration.lineThrough,
                                      decorationColor:
                                          context.colors.textSecondary,
                                    ),
                                  ),
                                if (discountPct > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.colors.successWash,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '$discountPct% OFF',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: context.colors.success,
                                      ),
                                    ),
                                  ),
                              ],
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: context.colors.surfaceSelected,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Quote after inspection',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: context.colors.mainInk,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? context.colors.actionPrimary
                            : context.colors.surface,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: context.colors.mainInk,
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (selected) ...[
                            Icon(
                              Icons.check_rounded,
                              size: 14,
                              color: context.colors.markOn(
                                context.colors.actionPrimary,
                              ),
                            ),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            selected ? 'Added' : 'Add',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? context.colors.onActionPrimary
                                  : context.colors.mainInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (warranty > 0 || quality.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  color: selected
                      ? context.colors.actionPrimary
                      : context.colors.surfaceSelected,
                  child: Row(
                    children: [
                      Icon(
                        Icons.verified_outlined,
                        size: 14,
                        color: selected
                            ? context.colors.markOn(
                                context.colors.actionPrimary,
                              )
                            : context.colors.mainInk,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          warranty > 0
                              ? '$warranty-month warranty included'
                                    '${quality.isNotEmpty ? ' · $quality' : ''}'
                              : quality,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? context.colors.onActionPrimary
                                : context.colors.mainInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
