import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/colors/app_colors.dart';
import '../../../core/format.dart';

/// Hero banner and itemised price deductions breakdown for [SellQuoteScreen].
class SellQuoteSummaryCard extends StatelessWidget {
  final Map<String, dynamic> model;
  final Map<String, dynamic> variant;
  final Map<String, dynamic> quote;

  const SellQuoteSummaryCard({
    super.key,
    required this.model,
    required this.variant,
    required this.quote,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(28),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${model['display_name']}',
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${variant['name']}',
                style: const TextStyle(
                  color: AppColors.mutedOnDark,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'YOUR SELLING PRICE',
                style: TextStyle(
                  color: AppColors.accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.9,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                inr((quote['price'] as num?) ?? 0),
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 38,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -1.2,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          width: 84,
          child: ImagePanel(
            image: model['image']?.toString(),
            height: 110,
            color: AppColors.primarySoftDark,
          ),
        ),
      ],
    ),
  );
}

class SellQuoteDeductionsCard extends StatelessWidget {
  final Map<String, dynamic> quote;

  const SellQuoteDeductionsCard({super.key, required this.quote});

  @override
  Widget build(BuildContext context) {
    final deductions = (quote['deductions'] as List?) ?? const [];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          PriceRow(
            'Max price for this variant',
            (quote['max_price'] as num?) ?? 0,
          ),
          for (final d in deductions)
            PriceRow(
              '${d['label']}',
              -((d['amount'] as num?) ?? 0),
              color: ((d['amount'] as num?) ?? 0) > 0
                  ? AppColors.error
                  : AppColors.success,
            ),
          const Divider(height: 16),
          PriceRow('You get', (quote['price'] as num?) ?? 0, bold: true),
        ],
      ),
    );
  }
}
