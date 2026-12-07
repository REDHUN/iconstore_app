import 'package:flutter/material.dart';

import '../../../core/colors/app_colors.dart';
import '../../../core/format.dart';

/// Certified badge, device name, active variant summary, and pricing breakdown.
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(10, 5, 12, 5),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 14,
                color: AppColors.accent,
              ),
              const SizedBox(width: 6),
              Text(
                '${product['phone_type_label'] ?? 'Refurbished'}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.white,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '${product['name'] ?? ''}',
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.8,
            height: 1.15,
            color: AppColors.textPrimary,
          ),
        ),
        if (chosenNames.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            chosenNames.join(' · '),
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 10,
          children: [
            Text(
              inr(price),
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                letterSpacing: -1,
                height: 1.1,
                color: AppColors.textPrimary,
              ),
            ),
            if (mrp > price)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  inr(mrp),
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                    decoration: TextDecoration.lineThrough,
                    decorationColor: AppColors.textSecondary,
                  ),
                ),
              ),
            if (savingPct > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.fill,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Save $savingPct%',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
