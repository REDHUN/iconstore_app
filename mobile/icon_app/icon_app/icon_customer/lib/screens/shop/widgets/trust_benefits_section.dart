import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../models/home_layout_model.dart';

/// The warranty / quality-checks / replacement / delivery strip.
///
/// The words are the server's: the app does not invent a warranty period, and
/// the same figure has to reach the product page, which is why nothing here is
/// written in the widget.
///
/// On the page that opens with the hero it is four columns between two
/// hairlines. On any other it is the row of cards it has always been.
class TrustBenefitsSection extends StatelessWidget {
  final HomeSectionModel section;

  /// Draws the columns of the new home design.
  final bool columns;

  /// Off when the strip is the first thing on the white sheet, which has an
  /// edge of its own.
  final bool ruleAbove;

  const TrustBenefitsSection({
    super.key,
    required this.section,
    this.columns = false,
    this.ruleAbove = true,
  });

  @override
  Widget build(BuildContext context) {
    if (columns) return _columns(context);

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

  Widget _columns(BuildContext context) {
    final items = [
      for (final item in section.items)
        (
          glyph: TrustColumns.glyphFor(
            '${item['icon_name'] ?? item['icon'] ?? 'warranty'}',
          ),
          label: '${item['title'] ?? item['label'] ?? ''}'.trim(),
        ),
    ].where((e) => e.label.isNotEmpty).toList();
    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: AppSpacing.pageH,
      child: TrustColumns(items: items, ruleAbove: ruleAbove),
    );
  }
}
