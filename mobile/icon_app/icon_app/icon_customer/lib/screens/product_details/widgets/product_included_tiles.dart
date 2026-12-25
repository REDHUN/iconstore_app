import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The assurance row: warranty, replacement window, delivery and, when the
/// backend reports one, battery health.
///
/// The same row the home page shows, in the same component, so a promise made
/// on the shelf is the identical promise on the page it opens. The warranty
/// length is the catalogue's own `warranty_months` and is never written into
/// this file — the bug this replaces had the page saying six months under a
/// home page that said twelve.
/// ─────────────────────────────────────────────────────────────────────────────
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
    final battery = batteryHealth?.trim();

    final items = <({IconData icon, String label})>[
      if (warrantyMonths > 0)
        (
          icon: TrustRow.glyphFor('warranty'),
          label: '$warrantyMonths-month warranty',
        ),
      (icon: TrustRow.glyphFor('returns'), label: '7-day replacement'),
      (icon: TrustRow.glyphFor('delivery'), label: 'Free delivery'),
      if (battery != null && battery.isNotEmpty)
        (icon: TrustRow.glyphFor('battery'), label: '$battery battery health'),
    ];
    if (items.isEmpty) return const SizedBox.shrink();

    // Three across is what the design shows and what a 360 dp phone can
    // hold. A fourth promise — battery health, when the catalogue reports
    // one — would squeeze all four to 82 dp each, which truncates
    // "6-month warranty" to something nobody can read, so four become two
    // rows of two instead of one row of four.
    final rows = items.length == 4
        ? [items.sublist(0, 2), items.sublist(2)]
        : [
            for (var i = 0; i < items.length; i += 3)
              items.sublist(i, i + 3 > items.length ? items.length : i + 3),
          ];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.s16),
            TrustRow(items: rows[i]),
          ],
        ],
      ),
    );
  }
}
