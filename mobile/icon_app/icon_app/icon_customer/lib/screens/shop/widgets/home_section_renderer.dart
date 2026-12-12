import 'package:flutter/material.dart';

import '../../../common/widgets/design/icon_navigation.dart';
import '../../../common/widgets/design/icon_product.dart';
import '../../../core/design.dart';
import '../models/home_layout_model.dart';
import 'announcement_strip.dart';
import 'banner_carousel_section.dart';
import 'brand_grid.dart';
import 'budget_grid.dart';
import 'compact_recently_viewed_section.dart';
import 'condition_grid_section.dart';
import 'countdown_sale_section.dart';
import 'editorial_featured_section.dart';
import 'featured_product_card.dart';
import 'large_promo_banner.dart';
import 'mixed_category_grid.dart';
import 'product_carousel_section.dart';
import 'product_grid_section.dart';
import 'promotional_strip.dart';
import 'ranked_product_list_section.dart';
import 'trust_benefits_section.dart';
import 'video_carousel.dart';

/// Centralized Server-Driven UI section registry.
///
/// Maps supported backend section types to predefined Flutter widgets.
/// Unknown section types or invalid configurations are skipped safely without
/// crashing the home page.
class HomeSectionRenderer extends StatelessWidget {
  final HomeSectionModel section;
  final Duration serverClockOffset;
  final List<Map<String, dynamic>> recentlyViewed;
  final bool Function(int productId) isWishlisted;
  final void Function(int productId, bool wishlisted) onWishlist;
  final void Function(Map<String, dynamic> product, String heroScope)
  onProductTap;
  final ValueChanged<NavActionModel> onAction;
  final VoidCallback? onOpenSearch;
  final VoidCallback? onOpenFilter;

  const HomeSectionRenderer({
    super.key,
    required this.section,
    required this.serverClockOffset,
    required this.recentlyViewed,
    required this.isWishlisted,
    required this.onWishlist,
    required this.onProductTap,
    required this.onAction,
    this.onOpenSearch,
    this.onOpenFilter,
  });

  static const Set<String> supportedTypes = {
    'announcement_strip',
    'search_bar',
    'banner_carousel',
    'product_carousel',
    'compact_product_carousel',
    'product_grid',
    'ranked_product_list',
    'editorial_featured_collection',
    'mixed_category_grid',
    'promotional_strip',
    'large_promo_banner',
    'budget_grid',
    'featured_product',
    'brand_grid',
    'condition_grid',
    'video_carousel',
    'countdown_sale',
    'recently_viewed',
    'compact_recently_viewed',
    'recommended_products',
    'trust_benefits',
    'trust_indicators',
    'spacer_divider',
  };

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final cfg = section.config;

    Widget? body;
    switch (section.type) {
      case 'announcement_strip':
        body = AnnouncementStripSection(section: section, onAction: onAction);

      case 'search_bar':
        if (onOpenSearch == null) return const SizedBox.shrink();
        body = Padding(
          padding: EdgeInsets.symmetric(horizontal: cfg.paddingHorizontal),
          child: IconSearchBar(
            readOnly: true,
            onTap: onOpenSearch,
            onFilter: onOpenFilter,
          ),
        );

      case 'banner_carousel':
        if (section.items.isEmpty) return const SizedBox.shrink();
        body = BannerCarouselSection(section: section, onAction: onAction);

      case 'product_carousel':
      case 'recommended_products':
        if (section.products.isEmpty) return const SizedBox.shrink();
        body = ProductCarouselSection(
          section: section,
          isWishlisted: isWishlisted,
          onWishlist: onWishlist,
          onProductTap: onProductTap,
          onAction: onAction,
        );

      case 'compact_product_carousel':
        if (section.products.isEmpty) return const SizedBox.shrink();
        body = ProductCarouselSection(
          section: section,
          overrideStyle: IconProductCardStyle.compact,
          heroPrefix: 'compact',
          isWishlisted: isWishlisted,
          onWishlist: onWishlist,
          onProductTap: onProductTap,
          onAction: onAction,
        );

      case 'recently_viewed':
      case 'compact_recently_viewed':
        if (recentlyViewed.isEmpty) return const SizedBox.shrink();
        body = CompactRecentlyViewedSection(
          section: section,
          recentlyViewed: recentlyViewed,
          onProductTap: onProductTap,
        );

      case 'ranked_product_list':
        if (section.products.isEmpty) return const SizedBox.shrink();
        body = RankedProductListSection(
          section: section,
          onProductTap: onProductTap,
          onAction: onAction,
        );

      case 'editorial_featured_collection':
        if (section.products.isEmpty) return const SizedBox.shrink();
        body = EditorialFeaturedSection(
          section: section,
          onProductTap: onProductTap,
          onAction: onAction,
        );

      case 'product_grid':
        if (section.products.isEmpty) return const SizedBox.shrink();
        body = ProductGridSection(
          section: section,
          isWishlisted: isWishlisted,
          onWishlist: onWishlist,
          onProductTap: onProductTap,
          onAction: onAction,
        );

      case 'mixed_category_grid':
        if (section.items.isEmpty) return const SizedBox.shrink();
        body = MixedCategoryGridSection(section: section, onAction: onAction);

      case 'promotional_strip':
        body = PromotionalStripSection(section: section, onAction: onAction);

      case 'large_promo_banner':
        body = LargePromoBannerSection(section: section, onAction: onAction);

      case 'budget_grid':
        if (section.items.isEmpty) return const SizedBox.shrink();
        body = BudgetGridSection(section: section, onAction: onAction);

      case 'featured_product':
        body = FeaturedProductSection(
          section: section,
          isWishlisted: isWishlisted,
          onWishlist: onWishlist,
          onProductTap: onProductTap,
        );

      case 'brand_grid':
        if (section.items.isEmpty) return const SizedBox.shrink();
        body = BrandGridSection(section: section, onAction: onAction);

      case 'condition_grid':
        if (section.items.isEmpty) return const SizedBox.shrink();
        body = ConditionGridSection(section: section, onAction: onAction);

      case 'video_carousel':
        if (section.items.isEmpty) return const SizedBox.shrink();
        body = VideoCarouselSection(
          section: section,
          isWishlisted: isWishlisted,
          onWishlist: onWishlist,
          onProductTap: onProductTap,
          onAction: onAction,
        );

      case 'countdown_sale':
        body = CountdownSaleSection(
          section: section,
          serverClockOffset: serverClockOffset,
          isWishlisted: isWishlisted,
          onWishlist: onWishlist,
          onProductTap: onProductTap,
          onAction: onAction,
        );

      case 'trust_benefits':
      case 'trust_indicators':
        if (section.items.isEmpty) return const SizedBox.shrink();
        body = TrustBenefitsSection(section: section);

      case 'spacer_divider':
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: cfg.dividerHeight / 2),
            if (cfg.showDividerLine)
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: cfg.paddingHorizontal,
                ),
                child: Divider(height: 1, thickness: 1, color: d.divider),
              ),
            SizedBox(height: cfg.dividerHeight / 2),
          ],
        );

      default:
        // Unknown section types are skipped safely for forward/backward compatibility.
        return const SizedBox.shrink();
    }

    return Padding(
      padding: EdgeInsets.only(top: cfg.paddingTop, bottom: cfg.paddingBottom),
      child: body,
    );
  }
}
