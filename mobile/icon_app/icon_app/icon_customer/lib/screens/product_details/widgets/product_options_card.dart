import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../product_details_view_model.dart';
import 'product_attribute_selector.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Every variant choice — condition, storage, colour, and whatever else the
/// catalogue asks — one under the other on the sheet.
///
/// In the catalogue's order, but for a colour that is shown as photographs:
/// that one comes first, close under the large photo it changes.
///
/// These choices together pick one phone, and the price in the bar below
/// answers all of them at once.
/// ─────────────────────────────────────────────────────────────────────────────
class ProductOptionsCard extends StatelessWidget {
  final List attributes;
  final Map<int, int> chosen;
  final bool Function(int attrId, int valueId) isAvailable;
  final void Function(int attrId, int valueId) onSelect;

  /// The photograph of the phone in one colour, when there is one.
  final ProductPhoto? Function(int valueId)? photoOf;

  /// What the phone costs with an option. Null when it is not sold like that.
  final num? Function(int attrId, int valueId)? priceOf;

  /// The MRP, and how far a price is under it in per cent.
  final num mrp;
  final int Function(num price)? savingOn;

  /// Opens the grade explainer. Offered on the condition attribute only, and
  /// only when the page has somewhere to send them.
  final VoidCallback? onGradeGuide;

  const ProductOptionsCard({
    super.key,
    required this.attributes,
    required this.chosen,
    required this.isAvailable,
    required this.onSelect,
    this.photoOf,
    this.priceOf,
    this.mrp = 0,
    this.savingOn,
    this.onGradeGuide,
  });

  /// Whether this attribute is the condition grade, and so the one that earns
  /// the guide link. Matched on the wording the catalogue uses for it.
  static bool isGrade(Object? name) {
    final n = '${name ?? ''}'.toLowerCase();
    return n.contains('condition') || n.contains('grade');
  }

  bool _hasPhotos(Object? attribute) =>
      attribute is Map &&
      ((attribute['values'] as List?) ?? const []).any(
        (v) =>
            v is Map &&
            v['color'] is String &&
            photoOf?.call(v['id'] as int) != null,
      );

  @override
  Widget build(BuildContext context) {
    final photos = attributes.where(_hasPhotos).toList();
    final ordered = [
      ...photos,
      ...attributes.where((a) => !photos.contains(a)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, raw) in ordered.indexed) ...[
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
      photoOf: photoOf,
      priceOf: priceOf,
      mrp: mrp,
      savingOn: savingOn,
      guideLabel: guided ? 'Grade guide' : null,
      onGuide: guided ? onGradeGuide : null,
    );
  }
}
