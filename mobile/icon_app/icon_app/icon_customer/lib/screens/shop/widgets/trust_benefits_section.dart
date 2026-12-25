import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../models/home_layout_model.dart';

/// The warranty / quality-checks / replacement / delivery strip.
///
/// The words are the server's: the app does not invent a warranty period, and
/// the same figure has to reach the product page, which is why nothing here is
/// written in the widget.
class TrustBenefitsSection extends StatelessWidget {
  final HomeSectionModel section;

  const TrustBenefitsSection({super.key, required this.section});

  @override
  Widget build(BuildContext context) {
    final items = <({IconData icon, String label})>[
      for (final item in section.items)
        (
          icon: TrustRow.glyphFor(
            '${item['icon_name'] ?? item['icon'] ?? 'warranty'}',
          ),
          label: '${item['title'] ?? item['label'] ?? ''}'.trim(),
        ),
    ].where((e) => e.label.isNotEmpty).toList();

    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: TrustRow(items: items),
    );
  }
}
