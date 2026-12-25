import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import 'product_attribute_selector.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Every variant choice — condition, storage, colour, and whatever else the
/// catalogue asks — one under the other on the sheet.
///
/// These choices together pick one phone, and the price in the bar below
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, raw) in attributes.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.s32),
          _selector(Map<String, dynamic>.from(raw as Map)),
        ],
      ],
    );
  }

  Widget _selector(Map<String, dynamic> attribute) {
    final guided = isGrade(attribute['name']) && onGradeGuide != null;
    return ProductAttributeSelector(
      attribute: attribute,
      chosenValueId: chosen[attribute['id']],
      isAvailable: isAvailable,
      onSelect: onSelect,
      guideLabel: guided ? 'Grade guide' : null,
      onGuide: guided ? onGradeGuide : null,
    );
  }
}
