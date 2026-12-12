import 'package:flutter/material.dart';

import '../../../core/colors/app_colors.dart';
import '../../../core/design.dart';

/// The reassurance block: warranty, replacement window, delivery and, when the
/// backend reports one, battery health.
///
/// One card holding a two-column grid, rather than three separate bordered
/// tiles in a row. Three cards side by side gave each promise about a third of
/// the screen, which forced every label to wrap mid-phrase; a single card lets
/// each line run its natural width and keeps the page to one card rhythm.
class ProductIncludedTiles extends StatelessWidget {
  final int warrantyMonths;
  final String? batteryHealth;

  const ProductIncludedTiles({
    super.key,
    required this.warrantyMonths,
    this.batteryHealth,
  });

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);

    final items = <(IconData, String)>[
      if (warrantyMonths > 0)
        (
          Icons.verified_user_outlined,
          '$warrantyMonths-month warranty',
        ),
      (Icons.autorenew_rounded, '7-day replacement'),
      (Icons.local_shipping_outlined, 'Free delivery'),
      if (batteryHealth != null && batteryHealth!.trim().isNotEmpty)
        (Icons.battery_full_rounded, '$batteryHealth battery health'),
    ];
    if (items.isEmpty) return const SizedBox.shrink();

    Widget cell((IconData, String) item) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(item.$1, size: 17, color: AppColors.primary),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            item.$2,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.3,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );

    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      final second = i + 1 < items.length ? items[i + 1] : null;
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: cell(items[i])),
            const SizedBox(width: 12),
            // An odd final item keeps its column rather than stretching
            // across both, so the grid stays a grid.
            Expanded(
              child: second == null ? const SizedBox.shrink() : cell(second),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: d.card,
        borderRadius: BorderRadius.circular(IconRadius.xxl),
        border: Border.all(color: d.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            rows[i],
          ],
        ],
      ),
    );
  }
}
