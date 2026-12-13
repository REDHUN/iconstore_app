import 'package:flutter/material.dart';

import '../../../common/widgets/design/icon_primitives.dart';
import '../../../common/widgets/design/icon_product.dart';
import '../../../common/widgets/store_product_widgets.dart';
import '../../../core/design.dart';
import '../../../state/wishlist_controller.dart';
import 'wishlist_card.dart';
import '../models/home_layout_model.dart';

/// Reusable horizontal product carousel supporting all card styles, View All,
/// and configurable card widths.
class ProductCarouselSection extends StatelessWidget {
  final HomeSectionModel section;
  final List<Map<String, dynamic>>? overrideProducts;
  final IconProductCardStyle? overrideStyle;
  final bool showCartAction;
  final String heroPrefix;
  final WishlistController wishlist;
  final void Function(Map<String, dynamic> product, String heroScope)
  onProductTap;
  final ValueChanged<NavActionModel> onAction;

  const ProductCarouselSection({
    super.key,
    required this.section,
    required this.wishlist,
    required this.onProductTap,
    required this.onAction,
    this.overrideProducts,
    this.overrideStyle,
    this.showCartAction = true,
    this.heroPrefix = 'sec',
  });

  @override
  Widget build(BuildContext context) {
    final products = overrideProducts ?? section.products;
    if (products.isEmpty) return const SizedBox.shrink();

    final cfg = section.config;
    final style =
        overrideStyle ?? IconProductCardStyle.fromString(cfg.cardStyle);
    final scope = '$heroPrefix-${section.id}';
    final count = products.length.clamp(0, cfg.limit);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cfg.showHeader && (section.title ?? '').isNotEmpty) ...[
          IconSectionHeader(
            section.title!,
            trailing: section.subtitle,
            actionLabel: cfg.showViewAll && section.action.type != 'none'
                ? cfg.viewAllLabel
                : null,
            onAction: cfg.showViewAll && section.action.type != 'none'
                ? () => onAction(section.action)
                : null,
          ),
          const SizedBox(height: IconSpace.heading),
        ],
        IconProductRail(
          itemCount: count,
          cardStyle: style,
          cardWidth: cfg.cardWidth,
          itemBuilder: (_, i) {
            final p = products[i];
            final pid = p['id'] as int? ?? 0;
            return WishlistCard(
              wishlist: wishlist,
              productId: pid,
              builder: (favourited, toggle) => StoreProductCard(
                product: p,
                style: style,
                showCartAction: showCartAction,
                heroScope: scope,
                wishlisted: favourited,
                onWishlist: toggle,
                onTap: () => onProductTap(p, scope),
              ),
            );
          },
        ),
      ],
    );
  }
}
