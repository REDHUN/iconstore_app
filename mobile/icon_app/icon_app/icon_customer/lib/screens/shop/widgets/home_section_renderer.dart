import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../common/widgets/design/icon_navigation.dart';
import '../../../core/design.dart';
import '../../../state/wishlist_controller.dart';
import '../../../theme/theme.dart';
import '../models/home_layout_model.dart';
import 'announcement_strip.dart';
import 'banner_carousel_section.dart';
import 'brand_grid.dart';
import 'budget_grid.dart';
import 'condition_grid_section.dart';
import 'countdown_sale_section.dart';
import 'editorial_featured_section.dart';
import 'featured_product_card.dart';
import 'home_heading.dart';
import 'large_promo_banner.dart';
import 'mixed_category_grid.dart';
import 'product_carousel_section.dart';
import 'product_grid_section.dart';
import 'promotional_strip.dart';
import 'quality_checks_section.dart';
import 'renewed_panel_section.dart';
import 'ranked_product_list_section.dart';
import 'service_links_section.dart';
import 'top_sellers.dart';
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

  /// Which phones are hearted. Each card listens to its own product's flag, so
  /// filling a heart in rebuilds that card and nothing else.
  final WishlistController wishlist;
  final void Function(Map<String, dynamic> product, String heroScope)
  onProductTap;
  final ValueChanged<NavActionModel> onAction;
  final VoidCallback? onOpenSearch;
  final VoidCallback? onOpenFilter;

  /// Where this section is on the white sheet of a page that opens with the
  /// hero, counting from 0. Null on every other home page.
  ///
  /// It is also how a section that has no `display_style` of its own — a shelf,
  /// the categories, the trust strip — knows which design it is part of. A
  /// layout from before the hero keeps the looks it was made with, even from a
  /// server that already sends the new colours.
  ///
  /// On the sheet the sections keep the design's own distance from each other,
  /// not the layout's: every layout carries the 8 dp padding of the old page,
  /// whether or not anyone chose it.
  final int? onSheet;

  const HomeSectionRenderer({
    super.key,
    required this.section,
    required this.serverClockOffset,
    required this.wishlist,
    required this.onProductTap,
    required this.onAction,
    this.onOpenSearch,
    this.onOpenFilter,
    this.onSheet,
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
    'renewed_panel',
    'video_carousel',
    'countdown_sale',
    'recommended_products',
    'trust_benefits',
    'trust_indicators',
    'quality_checks',
    'service_links',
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
          wishlist: wishlist,
          onProductTap: onProductTap,
          onAction: onAction,
          tinted: onSheet != null,
        );

      case 'compact_product_carousel':
        if (section.products.isEmpty) return const SizedBox.shrink();
        // There is one product card now, so "compact" is a width rather than
        // a different card: the shelf takes it from the section's card_width.
        body = ProductCarouselSection(
          section: section,
          heroPrefix: 'compact',
          wishlist: wishlist,
          onProductTap: onProductTap,
          onAction: onAction,
          tinted: onSheet != null,
        );

      case 'renewed_panel':
        body = RenewedPanelSection(
          section: section,
          wishlist: wishlist,
          onProductTap: onProductTap,
          onAction: onAction,
        );

      case 'ranked_product_list':
        if (section.products.isEmpty) return const SizedBox.shrink();
        body = onSheet != null
            ? TopSellers(
                section: section,
                onProductTap: onProductTap,
                onAction: onAction,
              )
            : RankedProductListSection(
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
          wishlist: wishlist,
          onProductTap: onProductTap,
          onAction: onAction,
        );

      case 'mixed_category_grid':
        if (section.items.isEmpty) return const SizedBox.shrink();
        body = MixedCategoryGridSection(
          section: section,
          onAction: onAction,
          tall: onSheet != null,
        );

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
          wishlist: wishlist,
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
          wishlist: wishlist,
          onProductTap: onProductTap,
          onAction: onAction,
        );

      case 'countdown_sale':
        body = CountdownSaleSection(
          section: section,
          serverClockOffset: serverClockOffset,
          wishlist: wishlist,
          onProductTap: onProductTap,
          onAction: onAction,
        );

      case 'trust_benefits':
      case 'trust_indicators':
        if (section.items.isEmpty) return const SizedBox.shrink();
        body = TrustBenefitsSection(
          section: section,
          columns: onSheet != null,
          ruleAbove: onSheet != 0,
        );

      case 'quality_checks':
        if (QualityChecksSection.checksOf(section).isEmpty) {
          return const SizedBox.shrink();
        }
        body = QualityChecksSection(section: section, onAction: onAction);

      case 'service_links':
        if (section.items.isEmpty) return const SizedBox.shrink();
        body = ServiceLinksSection(section: section, onAction: onAction);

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

    final place = onSheet;
    var above = cfg.paddingTop;
    var below = cfg.paddingBottom;
    if (place != null) {
      above = place == 0 ? AppHome.lead : AppHome.gap / 2;
      below = AppHome.gap / 2;
    }
    // The new heading brings some white of its own above its words.
    if (_hasHomeHeading) {
      above = math.max(0, above - HomeHeading.slackOf(context));
    }

    return Padding(
      padding: EdgeInsets.only(top: above, bottom: below),
      child: body,
    );
  }

  /// Whether this section opens with a [HomeHeading].
  bool get _hasHomeHeading {
    if (!HomeHeading.shownFor(section)) return false;
    return switch (section.type) {
      'service_links' => true,
      'brand_grid' => section.config.displayStyle == 'rail',
      'mixed_category_grid' =>
        onSheet != null || section.config.displayStyle == 'feature',
      'product_carousel' ||
      'recommended_products' ||
      'ranked_product_list' ||
      'compact_product_carousel' => onSheet != null,
      _ => false,
    };
  }
}
