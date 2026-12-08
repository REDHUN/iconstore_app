import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/colors/app_colors.dart';
import '../../../core/design.dart';
import '../../../core/format.dart';

/// Compact variant attribute selector supporting color pills and option chips.
class ProductAttributeSelector extends StatelessWidget {
  final Map<String, dynamic> attribute;
  final int? chosenValueId;
  final bool Function(int attrId, int valueId) isAvailable;
  final void Function(int attrId, int valueId) onSelect;

  const ProductAttributeSelector({
    super.key,
    required this.attribute,
    required this.chosenValueId,
    required this.isAvailable,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final attrId = attribute['id'] as int;
    final values = ((attribute['values'] as List?) ?? const [])
        .map((v) => Map<String, dynamic>.from(v as Map))
        .toList();
    final isColor = values.any((v) => v['color'] is String);
    final selected = values.firstWhere(
      (v) => v['id'] == chosenValueId,
      orElse: () => <String, dynamic>{},
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: '${attribute['name']}',
            children: [
              if (isColor && selected['name'] != null)
                TextSpan(
                  text: ' · ${selected['name']}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final value in values)
              if (isColor)
                _ColorChip(
                  attrId: attrId,
                  value: value,
                  selected: chosenValueId == value['id'],
                  available:
                      chosenValueId == value['id'] ||
                      isAvailable(attrId, value['id'] as int),
                  onSelect: onSelect,
                )
              else
                _OptionChip(
                  attrId: attrId,
                  value: value,
                  selected: chosenValueId == value['id'],
                  available:
                      chosenValueId == value['id'] ||
                      isAvailable(attrId, value['id'] as int),
                  onSelect: onSelect,
                ),
          ],
        ),
      ],
    );
  }
}

class _OptionChip extends StatelessWidget {
  final int attrId;
  final Map<String, dynamic> value;
  final bool selected;
  final bool available;
  final void Function(int attrId, int valueId) onSelect;

  const _OptionChip({
    required this.attrId,
    required this.value,
    required this.selected,
    required this.available,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final extra = (value['price_extra'] ?? 0) as num;
    final fg = selected ? AppColors.white : d.textPrimary;
    return Semantics(
      button: true,
      selected: selected,
      enabled: available,
      child: Opacity(
        opacity: available ? 1 : 0.45,
        child: Material(
          color: selected ? d.primary : (available ? d.card : d.background),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(IconRadius.md),
            side: BorderSide(
              color: selected ? d.primary : d.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(IconRadius.md),
            onTap: () {
              AppHaptics.tap();
              onSelect(attrId, value['id'] as int);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Text.rich(
                TextSpan(
                  text: '${value['name']}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: fg,
                    decoration: available ? null : TextDecoration.lineThrough,
                  ),
                  children: [
                    if (available && extra > 0)
                      TextSpan(
                        text: '  +${inr(extra)}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: selected ? d.accent : d.textSecondary,
                          decoration: TextDecoration.none,
                        ),
                      ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorChip extends StatelessWidget {
  final int attrId;
  final Map<String, dynamic> value;
  final bool selected;
  final bool available;
  final void Function(int attrId, int valueId) onSelect;

  const _ColorChip({
    required this.attrId,
    required this.value,
    required this.selected,
    required this.available,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final color = AppColors.fromHex(
      value['color']?.toString(),
      d.textSecondary,
    );
    return Semantics(
      button: true,
      selected: selected,
      enabled: available,
      child: Opacity(
        opacity: available ? 1 : 0.45,
        child: Material(
          color: available ? d.card : d.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(IconRadius.pill),
            side: BorderSide(
              color: selected ? d.primary : d.border,
              width: selected ? 1.75 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(IconRadius.pill),
            onTap: () {
              AppHaptics.tap();
              onSelect(attrId, value['id'] as int);
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 5, 11, 5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.swatchOutline),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${value['name']}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: d.textPrimary,
                      decoration: available ? null : TextDecoration.lineThrough,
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
}
