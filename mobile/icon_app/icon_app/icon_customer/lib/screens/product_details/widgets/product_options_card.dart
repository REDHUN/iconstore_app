import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import 'product_attribute_selector.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Every variant choice — condition, storage, colour — inside one card.
///
/// Each attribute used to be a loose block on the page background, so three
/// attributes read as three unrelated questions. Grouping them says what is
/// true: these choices together pick one phone, and the price in the bar below
/// answers all of them at once.
/// ─────────────────────────────────────────────────────────────────────────────
class ProductOptionsCard extends StatelessWidget {
  final List attributes;
  final Map<int, int> chosen;
  final bool Function(int attrId, int valueId) isAvailable;
  final void Function(int attrId, int valueId) onSelect;

  /// Opens the grade explainer. Offered on the condition attribute only, and
  /// only when the page has somewhere to send them.
  final VoidCallback? onGradeGuide;

  const ProductOptionsCard({
    super.key,
    required this.attributes,
    required this.chosen,
    required this.isAvailable,
    required this.onSelect,
    this.onGradeGuide,
  });

  /// Whether this attribute is the condition grade, and so the one that earns
  /// the guide link. Matched on the wording the catalogue uses for it.
  static bool isGrade(Object? name) {
    final n = '${name ?? ''}'.toLowerCase();
    return n.contains('condition') || n.contains('grade');
  }

  @override
  Widget build(BuildContext context) {
    if (attributes.isEmpty) return const SizedBox.shrink();
    final colors = context.colors;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s16),
      radius: AppRadius.panel,
      child: Column(
        // Stretch, not the default centre: each attribute block takes the
        // card's full width so its heading and options start on the same left
        // edge. Left to shrink-wrap, a two-option row centred itself and the
        // headings drifted with it.
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < attributes.length; i++) ...[
            if (i > 0) ...[
              const SizedBox(height: AppSpacing.s16),
              Divider(height: AppSize.hairline, color: colors.borderHairline),
              const SizedBox(height: AppSpacing.s16),
            ],
            Builder(
              builder: (_) {
                final attr = Map<String, dynamic>.from(attributes[i] as Map);
                final grade = isGrade(attr['name']);
                return ProductAttributeSelector(
                  attribute: attr,
                  chosenValueId: chosen[attr['id']],
                  isAvailable: isAvailable,
                  onSelect: onSelect,
                  guideLabel: grade && onGradeGuide != null
                      ? 'Grade guide'
                      : null,
                  onGuide: grade ? onGradeGuide : null,
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
