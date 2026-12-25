import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../../ui/components/fit_labels.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// One attribute of the device — condition, storage, colour — as a heading with
/// its options beneath.
///
/// Each option carries a second line saying what it costs: "Base price",
/// "+₹1,800", or "Sold out". That second line is the whole point of the
/// control — a shopper choosing storage is choosing a price, and making them
/// tap to find out which turns one decision into four.
///
/// An option that is sold out can still be tapped. Tapping it moves to a
/// combination that is in stock when there is one, and when there is none it is
/// how a customer asks to be told about exactly that phone.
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

    bool can(Map<String, dynamic> v) =>
        chosenValueId == v['id'] || isAvailable(attrId, v['id'] as int);
    void pick(Map<String, dynamic> v) {
      AppHaptics.tap();
      onSelect(attrId, v['id'] as int);
    }

    final title = Semantics(
      header: true,
      child: Text('${attribute['name']}', style: context.text.sectionSmall),
    );
    final guided = guideLabel != null && onGuide != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (guided)
          Row(
            children: [
              Expanded(child: title),
              const SizedBox(width: AppSpacing.s8),
              TextAction(label: guideLabel!, onPressed: onGuide),
            ],
          )
        else
          title,
        SizedBox(height: guided ? AppSpacing.s4 : AppSpacing.s12),
        if (values.any((v) => v['color'] is String))
          ColourSwatchPicker(
            colours: [
              for (final v in values)
                ProductColour(
                  id: v['id'] as int?,
                  name: '${v['name'] ?? ''}',
                  hex: v['color'] as String?,
                  available: can(v),
                ),
            ],
            selectedIndex: values.indexWhere((v) => v['id'] == chosenValueId),
            onChanged: (i) => pick(values[i]),
          )
        else
          LayoutBuilder(
            builder: (context, box) {
              final scaler = fitWords(
                context,
                labels: values.map((v) => '${v['name']}'),
                style: context.text.button,
                room: (box.maxWidth - AppSpacing.grid) / 2 - _OptionTile.edges,
              );
              Widget tile(Map<String, dynamic> v) => _OptionTile(
                label: '${v['name']}',
                scaler: scaler,
                note: _noteFor(v, can(v)),
                selected: chosenValueId == v['id'],
                onTap: () => pick(v),
              );
              return Column(
                children: [
                  for (var i = 0; i < values.length; i += 2) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.grid),
                    // The two in a row are as tall as the taller: at a large
                    // text setting one label wraps, and a row of
                    // ragged-bottomed buttons looks broken.
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: tile(values[i])),
                          const SizedBox(width: AppSpacing.grid),
                          Expanded(
                            child: i + 1 < values.length
                                ? tile(values[i + 1])
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
      ],
    );
  }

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
  final TextScaler scaler;
  final String note;
  final bool selected;
  final VoidCallback onTap;

  const _OptionTile({
    required this.label,
    required this.scaler,
    required this.note,
    required this.selected,
    required this.onTap,
  });

  /// What is not words, from one side to the other.
  static const edges = (AppSpacing.s16 + AppProduct.ring) * 2;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;

    return Semantics(
      selected: selected,
      child: AppPressable(
        onTap: onTap,
        semanticLabel: '$label, $note',
        child: AnimatedContainer(
          duration: AppMotion.of(context, AppMotion.micro),
          curve: AppMotion.curve,
          constraints: const BoxConstraints(minHeight: AppProduct.option),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s16,
            vertical: AppSpacing.s12,
          ),
          decoration: BoxDecoration(
            color: selected ? colors.surface : colors.surfaceMuted,
            borderRadius: AppRadius.panelR,
            border: Border.all(
              color: selected ? colors.accentSoft : colors.surfaceMuted,
              width: AppProduct.ring,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, textScaler: scaler, style: text.button),
              Text(
                note,
                style: text.caption.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
