import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/product_condition.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// What phone this is, what condition it is in, and what it costs.
///
/// The three answers the page exists to give, in the order a shopper asks
/// them. The eyebrow names the programme, the heading names the device, the
/// line under it says which configuration is on screen, and the price reads as
/// one sentence: what you pay, what it listed at, what that saves you. The
/// percentage is not repeated here — it is on the photograph already, and two
/// shapes saying the same number is one too many.
/// ─────────────────────────────────────────────────────────────────────────────
class ProductSummary extends StatelessWidget {
  final Map<String, dynamic> product;
  final num price;

  /// The MRP the saving is measured against.
  final num mrp;

  /// The chosen option names, in the catalogue's order: "128 GB", "Black".
  final List<String> chosenNames;

  /// The colour the shopper picked, when the photographs above do **not**
  /// belong to it. Shown as a caveat rather than left silent, because a page
  /// that says "Black" over a white phone is the bug this redesign fixes.
  final String? unphotographedColour;

  const ProductSummary({
    super.key,
    required this.product,
    required this.price,
    required this.mrp,
    required this.chosenNames,
    this.unphotographedColour,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final saving = mrp > price ? mrp - price : 0;
    final condition = ProductCondition.of(product);
    final label = (product['phone_type_label'] ?? condition.label).toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(label),
        const SizedBox(height: AppSpacing.s8),
        Text(displayName(product['name']), style: text.display),
        const SizedBox(height: AppSpacing.s8),
        // Just the configuration, and not the programme name again: the
        // eyebrow above has already said "iCON Renewed", and a line that
        // repeats it before getting to the storage makes the shopper read
        // past it to reach the part that changed when they tapped.
        if (chosenNames.isNotEmpty)
          Text(
            chosenNames.join(' \u00b7 '),
            style: text.body.copyWith(color: colors.textSecondary),
          ),
        if (unphotographedColour != null) ...[
          const SizedBox(height: AppSpacing.s4),
          Text(
            'Photos show another colour \u00b7 $unphotographedColour not pictured',
            style: text.caption.copyWith(color: colors.textTertiary),
          ),
        ],
        const SizedBox(height: AppSpacing.s12),
        // Wrap, not Row: at a large text setting the saving drops onto its own
        // line instead of overflowing the one above it.
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s4,
          children: [
            Text(inr(price), style: text.priceLarge),
            if (mrp > price) Text(inr(mrp), style: text.priceWas),
            if (saving > 0)
              Text(
                'You save ${inr(saving)}',
                style: text.bodyStrong.copyWith(color: colors.success),
              ),
          ],
        ),
      ],
    );
  }
}
