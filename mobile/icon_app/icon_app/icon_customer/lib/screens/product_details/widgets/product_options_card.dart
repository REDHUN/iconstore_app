import 'package:flutter/material.dart';

import '../../../core/design.dart';
import 'product_attribute_selector.dart';

/// Every variant choice — condition, storage, colour — inside one card.
///
/// Each attribute used to be a loose block on the page background, so three
/// attributes read as three unrelated questions. Grouping them says what is
/// true: these choices together pick one phone, and the price in the bar
/// below answers all of them at once.
class ProductOptionsCard extends StatelessWidget {
  final List attributes;
  final Map<int, int> chosen;
  final bool Function(int attrId, int valueId) isAvailable;
  final void Function(int attrId, int valueId) onSelect;

  const ProductOptionsCard({
    super.key,
    required this.attributes,
    required this.chosen,
    required this.isAvailable,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    if (attributes.isEmpty) return const SizedBox.shrink();
    final d = IconDesign.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: d.card,
        borderRadius: BorderRadius.circular(IconRadius.xxl),
        border: Border.all(color: d.border),
      ),
      child: Column(
        // Stretch, not the default centre: each attribute block takes the
        // card's full width so its heading and chips start on the same left
        // edge. Left to shrink-wrap, a two-chip row centred itself and the
        // headings drifted with it.
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < attributes.length; i++) ...[
            if (i > 0) ...[
              const SizedBox(height: 14),
              Divider(height: 1, color: d.border),
              const SizedBox(height: 14),
            ],
            ProductAttributeSelector(
              attribute: Map<String, dynamic>.from(attributes[i] as Map),
              chosenValueId: chosen[attributes[i]['id']],
              isAvailable: isAvailable,
              onSelect: onSelect,
            ),
          ],
        ],
      ),
    );
  }
}
