import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_glyph.dart';

/// One promise: "12-month warranty".
typedef TrustItem = ({AppGlyph glyph, String label});

/// ─────────────────────────────────────────────────────────────────────────────
/// The shop's promises as columns between two hairlines: an icon, and its words
/// underneath. The home page and the product page both draw this.
/// ─────────────────────────────────────────────────────────────────────────────
class TrustColumns extends StatelessWidget {
  final List<TrustItem> items;

  /// Off when something above it already draws an edge.
  final bool ruleAbove;

  const TrustColumns({super.key, required this.items, this.ruleAbove = true});

  /// The icon for one of the words the server sends.
  static AppGlyph glyphFor(String key) => switch (key) {
    'warranty' => AppGlyph.shield,
    'checks' || 'quality' || 'tested' => AppGlyph.checklist,
    'replacement' || 'returns' => AppGlyph.refresh,
    'delivery' || 'shipping' => AppGlyph.truck,
    'battery' || 'health' => AppGlyph.battery,
    _ => AppGlyph.check,
  };

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final colors = context.colors;
    final style = context.text.caption.copyWith(color: colors.textPrimary);

    // As in [TrustRow]: past this size a quarter of the screen is narrower
    // than "replacement", and four promises read better in two rows than cut.
    final large =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) >
        style.fontSize! * 1.15;
    final across = items.length > 2 && large ? 2 : items.length.clamp(1, 4);
    final rule = BorderSide(color: colors.border, width: AppSize.hairline);

    return DecoratedBox(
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
                  // A short last row shares the width out again, so that it
                  // stands in the middle rather than to one side.
                  for (var j = i; j < i + across && j < items.length; j++)
                    Expanded(
                      child: Padding(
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
    );
  }
}
