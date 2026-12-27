import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/product_condition.dart';
import '../../../theme/theme.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// What phone this is, what condition it is in, and what it costs.
///
/// The three answers the page exists to give, in the order a shopper asks
/// them. The first line names the programme, the heading names the device, the
/// line under it says which configuration is on screen, and the price reads as
/// one sentence: what you pay, what it listed at, how much less that is. The
/// same saving in rupees is on the bar below, beside the button.
/// ─────────────────────────────────────────────────────────────────────────────
class ProductSummary extends StatelessWidget {
  final Map<String, dynamic> product;
  final num price;

  /// The MRP the saving is measured against.
  final num mrp;
  final int savingPct;

  /// The chosen option names, in the catalogue's order: "128 GB", "Black".
  final List<String> chosenNames;

  /// Said beside the choice it is true of.
  final bool soldOut;

  const ProductSummary({
    super.key,
    required this.product,
    required this.price,
    required this.mrp,
    required this.savingPct,
    required this.chosenNames,
    this.soldOut = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final condition = ProductCondition.of(product);
    final label = (product['phone_type_label'] ?? condition.label).toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.label.copyWith(color: colors.accent)),
        Semantics(
          header: true,
          child: Text(displayName(product['name']), style: text.display),
        ),
        // Just the configuration, and not the programme name again: the line
        // above has already said "iCON Renewed", and a line that repeats it
        // before getting to the storage makes the shopper read past it to
        // reach the part that changed when they tapped.
        if (chosenNames.isNotEmpty || soldOut) ...[
          const SizedBox(height: AppSpacing.s4),
          Wrap(
            spacing: AppSpacing.s12,
            children: [
              if (chosenNames.isNotEmpty)
                Text(
                  chosenNames.join(', '),
                  style: text.body.copyWith(color: colors.textTertiary),
                ),
              if (soldOut)
                Text(
                  'Out of stock',
                  style: text.buttonSmall.copyWith(color: colors.danger),
                ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.s16),
        // Wrap, not Row: at a large text setting the saving drops onto its own
        // line instead of overflowing the one above it.
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.s12,
          runSpacing: AppSpacing.s4,
          children: [
            Text(inr(price), style: text.priceLarge),
            if (mrp > price)
              Text(
                inr(mrp),
                semanticsLabel: 'was ${inr(mrp)}',
                style: text.body.copyWith(
                  color: colors.textTertiary,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: colors.textTertiary,
                ),
              ),
            if (savingPct > 0)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s12,
                  vertical: AppSpacing.s4,
                ),
                decoration: BoxDecoration(
                  color: colors.successWash,
                  borderRadius: AppRadius.chipR,
                ),
                child: Text(
                  '$savingPct% off',
                  style: text.label.copyWith(color: colors.success),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
