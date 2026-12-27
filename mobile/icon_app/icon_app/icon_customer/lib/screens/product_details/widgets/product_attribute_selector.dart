import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../../ui/components/fit_labels.dart';
import '../product_details_view_model.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// One attribute of the device — condition, storage, colour — as a heading with
/// its options beneath.
///
/// Under a thin line, each option says what the phone costs with it, "₹99,900",
/// and what is saved on it, or "Out of stock". That is the whole point of the
/// control — a shopper choosing storage is choosing a price, and making them
/// tap to find out which turns one decision into four.
///
/// An option that is out of stock can still be tapped. Tapping it moves to a
/// combination that is in stock when there is one, and when there is none it is
/// how a customer asks to be told about exactly that phone.
/// ─────────────────────────────────────────────────────────────────────────────
class ProductAttributeSelector extends StatelessWidget {
  final Map<String, dynamic> attribute;
  final int? chosenValueId;
  final bool Function(int attrId, int valueId) isAvailable;
  final void Function(int attrId, int valueId) onSelect;

  /// The photograph of the phone in one colour, when there is one.
  final ProductPhoto? Function(int valueId)? photoOf;

  /// What the phone costs with an option. Null when it is not sold like that.
  final num? Function(int attrId, int valueId)? priceOf;

  /// The MRP, and how far a price is under it in per cent.
  final num mrp;
  final int Function(num price)? savingOn;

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
    this.photoOf,
    this.priceOf,
    this.mrp = 0,
    this.savingOn,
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

    // The chosen one as well: a phone nobody can buy must not look like one
    // that is there.
    bool can(Map<String, dynamic> v) => isAvailable(attrId, v['id'] as int);
    void pick(Map<String, dynamic> v) {
      AppHaptics.tap();
      onSelect(attrId, v['id'] as int);
    }

    final heading = Semantics(
      header: true,
      child: Text('${attribute['name']}', style: context.text.sectionSmall),
    );
    final swatches = values.any((v) => v['color'] is String);
    final colours = [
      if (swatches)
        for (final v in values) _colour(v, available: can(v)),
    ];
    final chosen = values.indexWhere((v) => v['id'] == chosenValueId);
    // Photos have no words under them, so the chosen one is named up here.
    final title = chosen >= 0 && colours.any((c) => c.photo != null)
        ? Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.s8,
            children: [
              heading,
              Text(
                colours[chosen].name,
                style: context.text.label.copyWith(
                  color: AppProduct.mark(context.colors),
                ),
              ),
            ],
          )
        : heading;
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
        if (swatches)
          ColourSwatchPicker(
            colours: colours,
            selectedIndex: chosen,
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
                offer: can(v) ? _offer(v) : null,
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

  ProductColour _colour(Map<String, dynamic> v, {required bool available}) {
    final photo = photoOf?.call(v['id'] as int);
    return ProductColour(
      id: v['id'] as int?,
      name: '${v['name'] ?? ''}',
      hex: v['color'] as String?,
      available: available,
      photo: photo?.url,
      cutout: photo?.cutout ?? false,
    );
  }

  /// What the phone costs with this option.
  ///
  /// The whole price, as the server has it for that phone, so that nobody has
  /// to add up. Where there is none, what the option costs on top.
  _Offer _offer(Map<String, dynamic> v) {
    final price = priceOf?.call(attribute['id'] as int, v['id'] as int);
    if (price != null && price > 0) {
      final saving = savingOn?.call(price) ?? 0;
      return (price: inr(price), saving: saving, was: inr(mrp));
    }
    final extra = (v['price_extra'] ?? 0) as num;
    return (
      price: extra > 0 ? '+${inr(extra)}' : 'Base price',
      saving: 0,
      was: '',
    );
  }
}

/// The price of an option, how far it is under the MRP in per cent, and the MRP.
typedef _Offer = ({String price, int saving, String was});

class _OptionTile extends StatelessWidget {
  final String label;
  final TextScaler scaler;

  /// Null when it is out of stock.
  final _Offer? offer;
  final bool selected;
  final VoidCallback onTap;

  const _OptionTile({
    required this.label,
    required this.scaler,
    required this.offer,
    required this.selected,
    required this.onTap,
  });

  /// What is not words, from one side to the other.
  static const edges = (AppSpacing.s16 + AppProduct.ring) * 2;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final offer = this.offer;
    final saves = offer != null && offer.saving > 0;

    return Semantics(
      selected: selected,
      child: AppPressable(
        onTap: onTap,
        semanticLabel: [
          label,
          offer?.price ?? 'out of stock',
          if (saves) ...['was ${offer.was}', '${offer.saving}% off'],
        ].join(', '),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                textScaler: scaler,
                style: selected
                    ? text.button
                    : text.button.copyWith(fontWeight: FontWeight.w500),
              ),
              Divider(
                height: AppSpacing.s16 + AppSize.hairline,
                thickness: AppSize.hairline,
                color: colors.border,
              ),
              if (offer == null)
                Text(
                  'Out of stock',
                  style: text.label.copyWith(color: colors.danger),
                )
              else ...[
                if (saves)
                  Wrap(
                    spacing: AppSpacing.s4,
                    children: [
                      Text(
                        '↓${offer.saving}%',
                        style: text.label.copyWith(color: colors.success),
                      ),
                      Text(offer.was, style: text.priceWas),
                    ],
                  ),
                Text(offer.price, style: text.button),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
