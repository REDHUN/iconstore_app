import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/colors/app_colors.dart';
import '../../../core/design.dart';
import '../../../core/format.dart';

/// Variant attribute selector supporting both color swatches and standard option tiles.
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

  double _optionExtent(BuildContext context, {required bool isColor}) {
    final scaled = MediaQuery.textScalerOf(context).scale(isColor ? 59 : 68);
    return scaled < IconSize.minTap ? IconSize.minTap : scaled;
  }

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
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: values.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            mainAxisExtent: _optionExtent(context, isColor: isColor),
          ),
          itemBuilder: (_, i) => isColor
              ? _ColorTile(
                  attrId: attrId,
                  value: values[i],
                  selected: chosenValueId == values[i]['id'],
                  available:
                      chosenValueId == values[i]['id'] ||
                      isAvailable(attrId, values[i]['id'] as int),
                  onSelect: onSelect,
                )
              : _OptionTile(
                  attrId: attrId,
                  value: values[i],
                  selected: chosenValueId == values[i]['id'],
                  available:
                      chosenValueId == values[i]['id'] ||
                      isAvailable(attrId, values[i]['id'] as int),
                  onSelect: onSelect,
                ),
        ),
      ],
    );
  }
}

class _OptionTile extends StatelessWidget {
  final int attrId;
  final Map<String, dynamic> value;
  final bool selected;
  final bool available;
  final void Function(int attrId, int valueId) onSelect;

  const _OptionTile({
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
        opacity: available ? 1 : 0.55,
        child: Material(
          color: selected ? d.primary : (available ? d.card : d.background),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(IconRadius.xl),
            side: BorderSide(
              color: selected ? d.primary : d.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(IconRadius.xl),
            onTap: () {
              AppHaptics.tap();
              onSelect(attrId, value['id'] as int);
            },
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${value['name']}',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  !available
                      ? 'Sold out'
                      : (extra > 0 ? '+${inr(extra)}' : 'Included'),
                  style: TextStyle(
                    fontSize: 12,
                    color: selected ? d.accent : d.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorTile extends StatelessWidget {
  final int attrId;
  final Map<String, dynamic> value;
  final bool selected;
  final bool available;
  final void Function(int attrId, int valueId) onSelect;

  const _ColorTile({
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
        opacity: available ? 1 : 0.6,
        child: Material(
          color: available ? d.card : d.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(IconRadius.xl),
            side: BorderSide(
              color: selected ? d.primary : d.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(IconRadius.xl),
            onTap: () {
              AppHaptics.tap();
              onSelect(attrId, value['id'] as int);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.swatchOutline),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${value['name']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: d.textPrimary,
                          ),
                        ),
                        Text(
                          available ? 'In stock' : 'Sold out',
                          style: TextStyle(
                            fontSize: 11,
                            color: d.textSecondary,
                          ),
                        ),
                      ],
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
