import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../state/wishlist_controller.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../models/home_layout_model.dart';
import 'home_heading.dart';
import 'wishlist_card.dart';

/// Reusable horizontal product shelf: a header, then cards that scroll
/// sideways with the next one peeking in from the edge.
///
/// The rail is as tall as one card and no taller — [ProductCard.extentFor]
/// measures that from the card's own type — so a shelf of phones does not
/// leave a band of empty white under it.
class ProductCarouselSection extends StatelessWidget {
  final HomeSectionModel section;
  final List<Map<String, dynamic>>? overrideProducts;
  final String heroPrefix;
  final WishlistController wishlist;
  final void Function(Map<String, dynamic> product, String heroScope)
  onProductTap;
  final ValueChanged<NavActionModel> onAction;

  /// Draws the cards of the new home design: the photo on its brand's tint, the
  /// words straight on the page.
  final bool tinted;

  const ProductCarouselSection({
    super.key,
    required this.section,
    required this.wishlist,
    required this.onProductTap,
    required this.onAction,
    this.overrideProducts,
    this.heroPrefix = 'sec',
    this.tinted = false,
  });

  @override
  Widget build(BuildContext context) {
    final products = overrideProducts ?? section.products;
    if (products.isEmpty) return const SizedBox.shrink();

    final cfg = section.config;
    final scope = '$heroPrefix-${section.id}';
    final count = products.length.clamp(0, cfg.limit);

    // The server may name a card width. Left to itself the shelf fits two
    // cards and lets the third peek in from the edge, which is what says the
    // row scrolls without a chevron having to say it.
    final screen = MediaQuery.sizeOf(context).width;
    final peekWidth = ((screen - AppSpacing.page * 2 - AppSpacing.grid) / 2.08)
        .clamp(144.0, 200.0);
    final named = cfg.cardWidth != null && cfg.cardWidth! > 0;
    final tint = tinted
        ? ProductCardTint.of(
            context,
            products.take(count),
            width: named
                ? cfg.cardWidth!.clamp(132.0, 320.0)
                : math.min(AppHome.shelfCard, peekWidth),
          )
        : null;
    final cardWidth =
        tint?.width ?? (named ? cfg.cardWidth!.clamp(132.0, 320.0) : peekWidth);
    final extent =
        tint?.heightOf(context) ?? ProductCard.extentFor(context, cardWidth);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (tint != null)
          HomeHeading(section: section, onAction: onAction)
        else if (cfg.showHeader && (section.title ?? '').isNotEmpty) ...[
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
        SizedBox(
          height: extent,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            itemCount: count,
            clipBehavior: Clip.none,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.grid),
            itemBuilder: (_, i) {
              final p = products[i];
              final pid = p['id'] as int? ?? 0;
              return SizedBox(
                width: cardWidth,
                child: WishlistCard(
                  wishlist: wishlist,
                  productId: pid,
                  builder: (favourited, onChanged) => ProductCard(
                    product: p,
                    saved: favourited,
                    onSavedChanged: onChanged,
                    tint: tint,
                    onTap: () => onProductTap(p, scope),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
