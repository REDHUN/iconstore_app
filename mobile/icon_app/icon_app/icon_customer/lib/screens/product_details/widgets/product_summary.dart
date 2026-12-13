import 'package:flutter/material.dart';

import '../../../core/colors/app_colors.dart';
import '../../../core/format.dart';
import '../../../core/product_condition.dart';
import '../../../theme/app_tokens.dart';

/// Device name, active variant summary, and the pricing line.
///
/// The price reads as one sentence — what you pay, what it listed at, what
/// that saves you — rather than a figure plus a percentage badge. The
/// percentage already sits on the photo above; repeating it as a pill here
/// made two different shapes say the same thing.
class ProductSummary extends StatelessWidget {
  final Map<String, dynamic> product;
  final num price;
  final int savingPct;
  final List<String> chosenNames;

  const ProductSummary({
    super.key,
    required this.product,
    required this.price,
    required this.savingPct,
    required this.chosenNames,
  });

  @override
  Widget build(BuildContext context) {
    final mrp = (product['new_price'] ?? 0) as num;
    final saving = mrp > price ? mrp - price : 0;
    final type = '${product['phone_type_label'] ?? 'iCON Renewed'}';
    // Keyed off the phone type rather than the label, because the label is the
    // storefront's wording and it changes: "iCON Renewed" lowercases to a
    // string that contains "new", so matching on text would mis-colour it.
    // [ProductCondition] is the one place that rule lives, and it is what the
    // chips on the product cards use, so the colour a phone wears in a list and
    // on its own page are the same colour.
    final condition = ProductCondition.of(product);

    // The condition class, stated plainly and without any certification
    // claim the business has not made. It rides on the variant line rather
    // than on a line of its own: a lone chip above the name cost a whole
    // row of height to say one word, and the name is what the eye wants
    // first on a page it has just opened.
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: condition.chipBackground,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        type,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          height: 1.2,
          color: condition.chipForeground,
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          displayName(product['name']),
          style: const TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            height: 1.2,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 7),
        // Wrap, not Row: at a large text scale the variant line drops below
        // the chip instead of being squeezed against it.
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            chip,
            if (chosenNames.isNotEmpty)
              Text(
                chosenNames.join(' \u00b7 '),
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.3,
                  color: AppColors.textSecondary,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        // Wrap, not Row: at a large text scale the saving drops to its own
        // line instead of overflowing the one above it.
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 2,
          children: [
            Text(
              inr(price),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.9,
                height: 1.2,
                color: AppColors.textPrimary,
              ),
            ),
            if (mrp > price)
              Text(
                inr(mrp),
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.2,
                  color: AppColors.textSecondary,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: AppColors.textSecondary,
                ),
              ),
            if (saving > 0)
              Text(
                'You save ${inr(saving)}',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                  color: AppTokens.success,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
