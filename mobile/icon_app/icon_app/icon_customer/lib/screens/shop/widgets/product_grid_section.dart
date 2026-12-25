import 'package:flutter/material.dart';

import '../../../state/wishlist_controller.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../models/home_layout_model.dart';
import 'wishlist_card.dart';

/// Reusable multi-column product grid driven by server section config.
///
/// The grid gives each tile a fixed main-axis extent rather than letting the
/// cards size themselves, which is what keeps the prices along a row on one
/// line — see [ProductCard.extentFor].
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
    final scope = 'grid-${section.id}';
    final count = products.length.clamp(0, cfg.limit);

    // Responsive column count: honour the admin's columns on phones, scale
    // safely on tablets.
    final width = MediaQuery.sizeOf(context).width;
    final cols = width >= 700
        ? (cfg.columns < 3 ? 4 : cfg.columns)
        : cfg.columns.clamp(1, 3);

    final gutter = cfg.paddingHorizontal;
    final tileWidth =
        (width - gutter * 2 - AppSpacing.grid * (cols - 1)) / cols;
    final extent = ProductCard.extentFor(context, tileWidth);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cfg.showHeader && (section.title ?? '').isNotEmpty) ...[
          SectionHeader(
            title: section.title!,
            subtitle: section.subtitle,
            actionLabel: cfg.viewAllLabel,
            onAction: cfg.showViewAll && section.action.type != 'none'
                ? () => onAction(section.action)
                : null,
          ),
          const SizedBox(height: AppSpacing.heading),
        ],
        Padding(
          padding: EdgeInsets.symmetric(horizontal: gutter),
          child: GridView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: count,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: AppSpacing.grid,
              crossAxisSpacing: AppSpacing.grid,
              mainAxisExtent: extent,
            ),
            itemBuilder: (_, i) {
              final p = products[i];
              final pid = p['id'] as int? ?? 0;
              return WishlistCard(
                wishlist: wishlist,
                productId: pid,
                builder: (favourited, onChanged) => ProductCard(
                  product: p,
                  saved: favourited,
                  onSavedChanged: onChanged,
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
