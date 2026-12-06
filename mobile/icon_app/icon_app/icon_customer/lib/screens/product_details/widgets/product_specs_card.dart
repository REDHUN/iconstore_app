import 'package:flutter/material.dart';

import '../../../core/colors/app_colors.dart';

/// Card displaying key device hardware specifications.
class ProductSpecsCard extends StatelessWidget {
  final Map specs;

  const ProductSpecsCard({super.key, required this.specs});

  String _label(String key) {
    final trimmed = key.replaceAll('_', ' ');
    return trimmed.isEmpty
        ? trimmed
        : trimmed[0].toUpperCase() + trimmed.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final rows = specs.entries
        .where((e) => e.value != null && e.value != false)
        .toList();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.headerBorder),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                border: i < rows.length - 1
                    ? const Border(
                        bottom: BorderSide(color: AppColors.headerBorder),
                      )
                    : null,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _label('${rows[i].key}'),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.headerMuted,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      '${rows[i].value}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.headerInk,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
