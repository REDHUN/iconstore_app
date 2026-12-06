import 'package:flutter/material.dart';

import '../../../core/colors/app_colors.dart';

/// Three reassurance tiles highlighting warranty, replacement window, and delivery.
class ProductIncludedTiles extends StatelessWidget {
  final int warrantyMonths;

  const ProductIncludedTiles({super.key, required this.warrantyMonths});

  @override
  Widget build(BuildContext context) {
    Widget tile(IconData icon, String text) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.headerBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: AppColors.headerGreen),
            const SizedBox(height: 8),
            Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                height: 1.35,
                fontWeight: FontWeight.w500,
                color: AppColors.headerInk,
              ),
            ),
          ],
        ),
      ),
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          tile(
            Icons.verified_user_outlined,
            '$warrantyMonths months\nwarranty',
          ),
          const SizedBox(width: 8),
          tile(Icons.autorenew_rounded, '7-day\nreplacement'),
          const SizedBox(width: 8),
          tile(Icons.local_shipping_outlined, 'Free\ndelivery'),
        ],
      ),
    );
  }
}
