import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// One attribute of the device — condition, storage, colour — as a labelled
/// heading with its options beneath.
///
/// The heading is the attribute's name and, on the condition attribute, the
/// link to the grade guide — nothing else. It used to carry the chosen value
/// too, which read as a third column crowded between the two and said what the
/// filled tile directly beneath it had already said. The colour row is the one
/// exception: a swatch cannot name itself, so that name sits under the row.
///
/// Each option carries a second line saying what it costs: "Base price",
/// "+₹1,800", or "Sold out". That second line is the whole point of the
/// control — a shopper choosing storage is choosing a price, and making them
/// tap to find out which turns one decision into four.
///
/// The name sits above the options rather than in a left column. A fixed label
/// column lines the attributes up neatly but charges every row ~84 dp for the
/// privilege, and on a 360 dp phone that was enough to break the colour
/// swatches onto a second line while leaving the storage row half empty.
/// ─────────────────────────────────────────────────────────────────────────────
class ProductAttributeSelector extends StatelessWidget {
  final Map<String, dynamic> attribute;
  final int? chosenValueId;
  final bool Function(int attrId, int valueId) isAvailable;
  final void Function(int attrId, int valueId) onSelect;

  /// Shown at the end of the heading row: the grade guide on the condition
  /// attribute, nothing on the others.
  final String? guideLabel;
  final VoidCallback? onGuide;

  const ProductAttributeSelector({
    super.key,
    required this.attribute,
    required this.chosenValueId,
    required this.isAvailable,
    required this.onSelect,
    this.guideLabel,
    this.onGuide,
  });

  @override
  Widget build(BuildContext context) {
    final attrId = attribute['id'] as int;
    final values = ((attribute['values'] as List?) ?? const [])
        .map((v) => Map<String, dynamic>.from(v as Map))
        .toList();
    if (values.isEmpty) return const SizedBox.shrink();

    final isColour = values.any((v) => v['color'] is String);
    bool can(Map<String, dynamic> v) =>
        chosenValueId == v['id'] || isAvailable(attrId, v['id'] as int);

    final selected = values.indexWhere((v) => v['id'] == chosenValueId);
    final colours = isColour
        ? [for (final v in values) _colourOf(v, can(v))]
        : const <ProductColour>[];
    final chosenColour = isColour && colours.isNotEmpty
        ? colours[(selected < 0 ? 0 : selected).clamp(0, colours.length - 1)]
        : null;

    final heading = Row(
      children: [
        if (chosenColour != null) ...[
          Eyebrow('${attribute['name']}'),
          const SizedBox(width: AppSpacing.s8),
          Flexible(
            child: Text(
              chosenColour.available
                  ? '· ${chosenColour.name}'
                  : '· ${chosenColour.name} · Sold out',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodySmall.copyWith(
                color: chosenColour.available
                    ? context.colors.textSecondary
                    : context.colors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ] else ...[
          Expanded(child: Eyebrow('${attribute['name']}')),
          if (guideLabel != null && onGuide != null) ...[
            const SizedBox(width: AppSpacing.s8),
            AppPressable(
              onTap: onGuide,
              enforceMinTap: false,
              semanticLabel: guideLabel,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s8 + 2,
                  vertical: AppSpacing.s4,
                ),
                decoration: BoxDecoration(
                  color: context.colors.surfaceMuted,
                  borderRadius: AppRadius.chipR,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 14,
                      color: context.colors.actionPrimary,
                    ),
                    const SizedBox(width: AppSpacing.s4),
                    Text(
                      guideLabel!,
                      style: context.text.caption.copyWith(
                        color: context.colors.actionPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ],
    );

    final Widget options;
    if (isColour) {
      options = ColourSwatchPicker(
        colours: colours,
        selectedIndex: selected < 0 ? 0 : selected,
        showSelectedLabel: false,
        onChanged: (i) {
          AppHaptics.tap();
          onSelect(attrId, values[i]['id'] as int);
        },
      );
    } else {
      final tiles = [
        for (final v in values)
          _OptionTile(
            label: '${v['name']}',
            note: _noteFor(v, can(v)),
            selected: chosenValueId == v['id'],
            available: can(v),
            onTap: () {
              AppHaptics.tap();
              onSelect(attrId, v['id'] as int);
            },
          ),
      ];
      // Up to three choices split the row evenly, which is how the design
      // shows condition and storage. Past three, equal columns would each be
      // too narrow for "Excellent" plus "+₹1,600", so they wrap at their own
      // widths instead.
      options = tiles.length <= 3
          // IntrinsicHeight, so the three cells match the tallest of them
          // rather than each shrink-wrapping: at a large text setting one
          // label wraps and a row of ragged-bottomed buttons looks broken.
          ? IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < tiles.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.s8),
                    Expanded(child: tiles[i]),
                  ],
                ],
              ),
            )
          : Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: tiles,
            );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        heading,
        const SizedBox(height: AppSpacing.s12),
        options,
      ],
    );
  }

  ProductColour _colourOf(Map<String, dynamic> v, bool available) =>
      ProductColour(
        id: v['id'] as int?,
        name: '${v['name'] ?? ''}',
        hex: v['color'] as String?,
        available: available,
      );

  /// What this option costs on top, or that it cannot be had.
  ///
  /// "Base price" rather than an empty line, so the cheapest choice is stated
  /// as a choice instead of looking like missing data next to "+₹1,800".
  String _noteFor(Map<String, dynamic> v, bool available) {
    if (!available) return 'Sold out';
    final extra = (v['price_extra'] ?? 0) as num;
    return extra > 0 ? '+${inr(extra)}' : 'Base price';
  }
}

class _OptionTile extends StatelessWidget {
  final String label;
  final String note;
  final bool selected;
  final bool available;
  final VoidCallback onTap;

  const _OptionTile({
    required this.label,
    required this.note,
    required this.selected,
    required this.available,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;

    final fill = selected
        ? colors.surfaceSelected
        : (available ? colors.surface : colors.surfaceMuted);
    final edge = selected
        ? colors.actionPrimary
        : (available ? colors.border : colors.borderHairline);
    final ink = selected
        ? colors.actionPrimary
        : (available ? colors.textPrimary : colors.textDisabled);
    final noteInk = selected
        ? colors.actionPrimary.withValues(alpha: 0.85)
        : (available ? colors.textTertiary : colors.textDisabled);

    return AppPressable(
      onTap: available ? onTap : null,
      semanticLabel: '$label, $note',
      isButton: true,
      child: Semantics(
        selected: selected,
        enabled: available,
        child: AnimatedContainer(
          duration: AppMotion.micro,
          curve: AppMotion.curve,
          constraints: const BoxConstraints(minHeight: AppSize.minTap),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s12,
            vertical: AppSpacing.s8 + 2,
          ),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: AppRadius.panelR,
            border: Border.all(
              color: edge,
              width: selected ? 1.5 : AppSize.hairline,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: text.label.copyWith(
                  color: ink,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  decoration: available ? null : TextDecoration.lineThrough,
                  decorationColor: ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                note,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: text.caption.copyWith(color: noteInk),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
