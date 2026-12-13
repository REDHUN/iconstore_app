import 'package:flutter/material.dart';

import '../../../common/widgets/design/icon_primitives.dart';
import '../../../common/widgets/design/icon_product.dart';
import '../../../common/widgets/store_product_widgets.dart';
import '../../../core/design.dart';
import '../../../state/wishlist_controller.dart';
import 'wishlist_card.dart';
import '../models/home_layout_model.dart';

/// Horizontal promotional featured product card using real backend pricing and stock.
class FeaturedProductSection extends StatelessWidget {
  final HomeSectionModel section;
  final WishlistController wishlist;
  final void Function(Map<String, dynamic> product, String heroScope)
  onProductTap;

  const FeaturedProductSection({
    super.key,
    required this.section,
    required this.wishlist,
    required this.onProductTap,
  });

  @override
  Widget build(BuildContext context) {
    final items = section.items;
    if (items.isEmpty && section.products.isEmpty) {
      return const SizedBox.shrink();
    }

    final cfg = section.config;
    final scope = 'featured-${section.id}';
    final cards = <Map<String, dynamic>>[];

    for (final item in items) {
      final rawProd = item['product'];
      if (rawProd is Map) {
        final p = Map<String, dynamic>.from(rawProd);
        if (item['badge_text'] != null &&
            '${item['badge_text']}'.trim().isNotEmpty) {
          p['promo_label'] = item['badge_text'];
        }
        cards.add(p);
      }
    }
    if (cards.isEmpty) {
      cards.addAll(section.products);
    }
    if (cards.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cfg.showHeader && (section.title ?? '').isNotEmpty) ...[
          IconSectionHeader(section.title!, trailing: section.subtitle),
          const SizedBox(height: IconSpace.heading),
        ],
        Padding(
          padding: EdgeInsets.symmetric(horizontal: cfg.paddingHorizontal),
          child: Column(
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(height: IconSpace.md),
                WishlistCard(
                  wishlist: wishlist,
                  productId: cards[i]['id'] as int? ?? 0,
                  builder: (favourited, toggle) => StoreProductCard(
                    product: cards[i],
                    style: IconProductCardStyle.featured,
                    heroScope: scope,
                    wishlisted: favourited,
                    onWishlist: toggle,
                    onTap: () => onProductTap(cards[i], scope),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
