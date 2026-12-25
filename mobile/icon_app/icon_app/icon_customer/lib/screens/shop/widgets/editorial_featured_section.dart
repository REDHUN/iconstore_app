import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart' show NetImage;
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../models/home_layout_model.dart';

/// A collection tile: an eyebrow, a name, a line about it, and the phones in
/// it fanned out beside the words.
///
/// One tile for the whole collection rather than a hero card plus two cards
/// underneath. The three cards were three prices for a block whose job is to
/// get someone into the collection, and the hero's price was the only one of
/// the three a shopper could act on.
class EditorialFeaturedSection extends StatelessWidget {
  final HomeSectionModel section;
  final void Function(Map<String, dynamic> product, String heroScope)
  onProductTap;
  final ValueChanged<NavActionModel> onAction;

  const EditorialFeaturedSection({
    super.key,
    required this.section,
    required this.onProductTap,
    required this.onAction,
  });

  static String? _str(Object? v) {
    if (v == null) return null;
    final s = '$v'.trim();
    return (s.isEmpty || s == 'null' || s == 'false') ? null : s;
  }

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final products = section.products;
    if (products.isEmpty) return const SizedBox.shrink();

    final cfg = section.config;
    final title = _str(section.title) ?? 'Collection';
    final subtitle = _str(section.subtitle);
    final eyebrow = _str(cfg.editorialLabel) ?? 'COLLECTION';
    final actionLabel = cfg.showViewAll ? cfg.viewAllLabel : null;

    // At most three phones in the fan: a fourth is a sliver of a phone behind
    // two others, which reads as a rendering artefact rather than as more.
    final fan = products.take(3).toList();

    return Padding(
      padding: AppSpacing.pageH,
      child: AppCard(
        onTap: section.action.type != 'none'
            ? () => onAction(section.action)
            : null,
        semanticLabel: [eyebrow, title, ?subtitle].join(', '),
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Eyebrow(eyebrow),
                  const SizedBox(height: AppSpacing.s8),
                  Text(title, style: text.section),
                  if (subtitle != null) ...[
                    const SizedBox(height: AppSpacing.s4),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall,
                    ),
                  ],
                  if (actionLabel != null) ...[
                    const SizedBox(height: AppSpacing.s12),
                    TextAction(
                      label: actionLabel,
                      trailingIcon: Icons.arrow_forward_rounded,
                      onPressed: section.action.type != 'none'
                          ? () => onAction(section.action)
                          : null,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s12),
            _Fan(products: fan),
          ],
        ),
      ),
    );
  }
}

/// The phones, overlapped so the collection reads as a set rather than as one
/// product with some space beside it.
class _Fan extends StatelessWidget {
  final List<Map<String, dynamic>> products;

  const _Fan({required this.products});

  /// How much of each phone behind the front one stays visible.
  static const _peek = 34.0;
  static const _height = 104.0;
  static const _width = 62.0;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: _height,
      width: _width + _peek * (products.length - 1),
      child: Stack(
        children: [
          // Drawn back to front, so the first phone the server sent is the one
          // in front.
          for (final (i, p) in products.indexed.toList().reversed)
            Positioned(
              left: _peek * i,
              top: 0,
              bottom: 0,
              width: _width,
              child: NetImage(
                EditorialFeaturedSection._str(p['image']),
                height: _height,
              ),
            ),
        ],
      ),
    );
  }
}
