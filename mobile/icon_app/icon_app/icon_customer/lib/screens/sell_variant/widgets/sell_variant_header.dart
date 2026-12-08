import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/colors/app_colors.dart';
import '../../../core/format.dart';

/// Model hero card and variant tile widgets for the Sell Variant selection screen.
class SellVariantHeader extends StatelessWidget {
  final Map<String, dynamic> model;

  const SellVariantHeader({super.key, required this.model});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      children: [
        NetImage(model['image']?.toString(), height: 170),
        const SizedBox(height: 12),
        Text(
          '${model['display_name']}',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
          ),
        ),
      ],
    ),
  );
}

class SellVariantTile extends StatelessWidget {
  final Map<String, dynamic> variant;
  final VoidCallback onTap;

  const SellVariantTile({
    super.key,
    required this.variant,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: SelectTile(
      title: '${variant['name']}',
      selected: false,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'Get up to',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
              Text(
                inr((variant['max_price'] as num?) ?? 0),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right, color: AppColors.textSecondary),
        ],
      ),
      onTap: onTap,
    ),
  );
}
