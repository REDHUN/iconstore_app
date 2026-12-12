import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/colors/app_colors.dart';
import '../../../core/design.dart';
import '../../../core/format.dart';

/// One attribute of the device — condition, storage, colour — as a heading
/// with its options beneath.
///
/// The name sits above the chips rather than in a left column. A fixed label
/// column lines the attributes up neatly but charges every row ~84 dp for
/// the privilege, and on a 360 dp phone that was enough to break the colour
/// swatches onto a second line while leaving the storage row half empty.
/// Full width per attribute keeps each set of choices on one line.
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

    final options = <Widget>[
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
    ];

    // The chosen colour is named in the heading, because a swatch alone does
    // not say which of three greys you picked.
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
                  text: '  ${selected['name']}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            height: 1.25,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: options),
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

    // Second line: what the option costs on top, or that it cannot be had.
    final String? note = !available
        ? 'Sold out'
        : (extra > 0 ? '+${inr(extra)}' : null);

    final fg = selected ? AppColors.white : d.textPrimary;
    final noteColor = selected
        ? d.accent
        : (available ? d.textSecondary : d.textSecondary);

    return Semantics(
      button: true,
      selected: selected,
      enabled: available,
      child: Opacity(
        opacity: available ? 1 : 0.55,
        child: Material(
          color: selected ? d.primary : d.card,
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
            child: ConstrainedBox(
              // Every chip clears the 44 dp target even when it is a single
              // short line like "64 GB".
              constraints: const BoxConstraints(minWidth: 62, minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 6,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${value['name']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                        color: fg,
                      ),
                    ),
                    if (note != null) ...[
                      const SizedBox(height: 1),
                      Text(
                        note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          height: 1.2,
                          color: noteColor,
                        ),
                      ),
                    ],
                  ],
                ),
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
        opacity: available ? 1 : 0.55,
        child: Material(
          color: d.card,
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
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(7, 5, 13, 5),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.swatchOutline),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      '${value['name']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        height: 1.2,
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
      ),
    );
  }
}
