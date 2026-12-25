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

  static AppGlyph _glyph(String key) => switch (key) {
    'warranty' => AppGlyph.shield,
    'checks' || 'quality' || 'tested' => AppGlyph.checklist,
    'replacement' || 'returns' => AppGlyph.refresh,
    'delivery' || 'shipping' => AppGlyph.truck,
    'battery' || 'health' => AppGlyph.battery,
    _ => AppGlyph.check,
  };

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
    final colors = context.colors;
    final style = context.text.caption.copyWith(color: colors.textPrimary);
    final items = [
      for (final item in section.items)
        (
          glyph: _glyph('${item['icon_name'] ?? item['icon'] ?? 'warranty'}'),
          label: '${item['title'] ?? item['label'] ?? ''}'.trim(),
        ),
    ].where((e) => e.label.isNotEmpty).toList();
    if (items.isEmpty) return const SizedBox.shrink();

    // As in [TrustRow]: past this size a quarter of the screen is narrower
    // than "replacement", and four promises read better in two rows than cut.
    final large =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) >
        style.fontSize! * 1.15;
    final across = items.length > 2 && large ? 2 : items.length.clamp(1, 4);
    final rule = BorderSide(color: colors.border, width: AppSize.hairline);

    return Padding(
      padding: AppSpacing.pageH,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: ruleAbove ? rule : BorderSide.none, bottom: rule),
        ),
        child: Padding(
          padding: EdgeInsets.only(
            top: ruleAbove ? AppSpacing.s24 : 0,
            bottom: AppSpacing.s24,
          ),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i += across) ...[
                if (i > 0) const SizedBox(height: AppSpacing.s20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var j = i; j < i + across; j++)
                      Expanded(
                        child: j >= items.length
                            ? const SizedBox.shrink()
                            : Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.s4 / 2,
                                ),
                                child: MergeSemantics(
                                  child: Column(
                                    children: [
                                      AppIcon(items[j].glyph),
                                      const SizedBox(height: AppSpacing.s8),
                                      Text(
                                        items[j].label,
                                        textAlign: TextAlign.center,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: style,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
