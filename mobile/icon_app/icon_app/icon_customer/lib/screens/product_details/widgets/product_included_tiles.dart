import 'package:flutter/material.dart';

import '../../../ui/components/components.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The assurance row: warranty, replacement window, delivery and, when the
/// backend reports one, battery health.
///
/// The same columns the home page shows, in the same component, so a promise
/// made on the shelf is the identical promise on the page it opens. The
/// warranty length is the catalogue's own `warranty_months` and is never
/// written into this file — the bug this replaces had the page saying six
/// months under a home page that said twelve.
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
    final battery = batteryHealth?.trim() ?? '';
    return TrustColumns(
      items: [
        if (warrantyMonths > 0)
          (glyph: AppGlyph.shield, label: '$warrantyMonths-month warranty'),
        (glyph: AppGlyph.refresh, label: '7-day replacement'),
        (glyph: AppGlyph.truck, label: 'Free delivery'),
        if (battery.isNotEmpty)
          (glyph: AppGlyph.battery, label: '$battery battery health'),
      ],
    );
  }
}
