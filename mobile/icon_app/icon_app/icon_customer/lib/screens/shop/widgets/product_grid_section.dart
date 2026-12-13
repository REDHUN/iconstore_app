import 'package:flutter/material.dart';

import '../../../common/widgets/design/icon_primitives.dart';
import '../../../common/widgets/design/icon_product.dart';
import '../../../common/widgets/store_product_widgets.dart';
import '../../../core/design.dart';
import '../../../state/wishlist_controller.dart';
import 'wishlist_card.dart';
import '../models/home_layout_model.dart';

/// Reusable multi-column product grid driven by server section config.
class ProductGridSection extends StatelessWidget {
  final HomeSectionModel section;
  final WishlistController wishlist;
  final void Function(Map<String, dynamic> product, String heroScope)
  onProductTap;
  final ValueChanged<NavActionModel> onAction;

  const ProductGridSection({
    super.key,
    required this.section,
    required this.wishlist,
    required this.onProductTap,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final products = section.products;
    if (products.isEmpty) return const SizedBox.shrink();

    final cfg = section.config;
    final style = IconProductCardStyle.fromString(cfg.cardStyle);
    final scope = 'grid-${section.id}';
    final count = products.length.clamp(0, cfg.limit);

    // Responsive column count: honor admin columns on phones, scale safely on tablets
    final width = MediaQuery.sizeOf(context).width;
    final cols = width >= 700
        ? (cfg.columns < 3 ? 4 : cfg.columns)
        : cfg.columns.clamp(1, 3);
    final extent = IconProductCard.extentFor(context, style);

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
        Padding(
          padding: EdgeInsets.symmetric(horizontal: cfg.paddingHorizontal),
          child: GridView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: count,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: IconSpace.grid,
              crossAxisSpacing: IconSpace.grid,
              mainAxisExtent: extent,
            ),
            itemBuilder: (_, i) {
              final p = products[i];
              final pid = p['id'] as int? ?? 0;
              return WishlistCard(
                wishlist: wishlist,
                productId: pid,
                builder: (favourited, toggle) => StoreProductCard(
                  product: p,
                  style: style,
                  heroScope: scope,
                  wishlisted: favourited,
                  onWishlist: toggle,
                  onTap: () => onProductTap(p, scope),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
