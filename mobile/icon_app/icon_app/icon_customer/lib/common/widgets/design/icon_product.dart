import 'package:flutter/material.dart';

import '../../../core/colors/app_colors.dart';

import '../../../core/design.dart';
import '../../../core/format.dart';
import '../../../core/motion.dart';
import '../common.dart' show AppHaptics, NetImage;
import '../animations/animated_favourite_button.dart';
import 'icon_primitives.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Product presentation: the card, and the grid it sits in.
/// ─────────────────────────────────────────────────────────────────────────────

/// One phone, as the catalogue and the marketplace both show it.
///
/// Built from the `/shop/products` card payload, so the Store and the
/// Marketplace share one card and one set of proportions. Everything below the
/// image is a fixed-height block, which is what keeps the rows of a two-column
/// grid level and stops a long product name from pushing a price out of line.
class IconProductCard extends StatelessWidget {
  /// The product card map: id, name, image, price, new_price, saving_pct,
  /// warranty_months, brand, and optionally storage / condition / grade.
  final Map<String, dynamic> product;

  final VoidCallback? onTap;

  /// Shown in the top-right of the image panel. Null hides it.
  final bool wishlisted;
  final ValueChanged<bool>? onWishlist;

  /// The add-to-cart control. Null leaves the price row full width, which is
  /// what the marketplace wants: a used phone is contacted for, not added.
  final Widget? action;

  /// Marketplace cards show the seller's own photograph, which is rarely shot
  /// against white, so it is allowed to fill the panel. Catalogue photos are
  /// always contained, so they are never cropped.
  final bool coverImage;

  /// Extra line under the title, e.g. a location or a posted-at time.
  final String? footnote;

  /// Optional Hero tag for the product image. Kept caller-scoped so the same
  /// phone shown in multiple sections (e.g. Deals and Recently viewed) never
  /// shares a duplicate tag on the same route.
  final Object? heroTag;

  const IconProductCard({
    super.key,
    required this.product,
    this.onTap,
    this.wishlisted = false,
    this.onWishlist,
    this.action,
    this.coverImage = false,
    this.footnote,
    this.heroTag,
  });

  /// The grid's main-axis extent for this card. Kept here so the card and the
  /// grid can never disagree about how tall a card is.
  static const gridExtent = IconSize.productCard;

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final p = product;

    final price = (p['price'] ?? 0) as num;
    final was = (p['new_price'] ?? p['was_price'] ?? 0) as num;
    final saving = (p['saving_pct'] ?? 0) as num;
    final warranty = (p['warranty_months'] ?? 0) as num;

    // The meta line carries only what is not already in the name: repeating
    // the brand or the model there is what made the old cards feel noisy.
    final meta = <String>[
      if ('${p['phone_type_label'] ?? ''}'.isNotEmpty)
        '${p['phone_type_label']}',
      if ('${p['storage'] ?? ''}'.isNotEmpty) '${p['storage']}',
      if ('${p['condition_label'] ?? p['grade'] ?? ''}'.isNotEmpty)
        '${p['condition_label'] ?? p['grade']}',
      if (warranty > 0) '${warranty.toInt()}M warranty',
    ].join(' · ');

    return IconCard(
      onTap: onTap,
      padding: const EdgeInsets.all(IconSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Photo, discount, wishlist ────────────────────────────────────
          Expanded(
            child: IconImagePanel(
              padding: const EdgeInsets.all(6),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: _maybeHero(
                      LayoutBuilder(
                        builder: (_, c) => NetImage(
                          p['image'] as String?,
                          height: c.maxHeight,
                          fit: coverImage ? BoxFit.cover : BoxFit.contain,
                          bleed: coverImage,
                        ),
                      ),
                    ),
                  ),
                  if (saving > 0)
                    Positioned(
                      left: 0,
                      top: 0,
                      child: IconBadge.accent('${saving.toInt()}% off'),
                    ),
                  if (onWishlist != null)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: AnimatedFavouriteButton(
                        value: wishlisted,
                        size: 30,
                        onChanged: onWishlist,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: IconSpace.sm),

          // ── Name ─────────────────────────────────────────────────────────
          // Two lines are always reserved, even for a one-line name, so every
          // card in a row gives its photo the same height and the meta and
          // price lines below sit on the same baseline across the row.
          SizedBox(
            height:
                MediaQuery.textScalerOf(
                  context,
                ).scale(IconType.product.fontSize!) *
                IconType.product.height! *
                2,
            child: Text(
              '${p['name']}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: IconType.product,
            ),
          ),

          // ── Meta: storage, condition, warranty ───────────────────────────
          if (meta.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              meta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: IconType.caption.copyWith(fontSize: 11.5),
            ),
          ],
          if (footnote != null) ...[
            const SizedBox(height: 2),
            Text(
              footnote!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: IconType.caption.copyWith(
                fontSize: 11.5,
                color: d.textSecondary,
              ),
            ),
          ],

          const SizedBox(height: IconSpace.xs),

          // ── Price and the add control ────────────────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      inr(price),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: IconType.price.copyWith(fontSize: 17),
                    ),
                    if (was > price)
                      Text(
                        inr(was),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: IconType.priceWas,
                      ),
                  ],
                ),
              ),
              if (action != null) ...[
                const SizedBox(width: IconSpace.xs),
                action!,
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _maybeHero(Widget child) =>
      heroTag == null ? child : Hero(tag: heroTag!, child: child);
}

/// The square add-to-cart control on a product card.
///
/// Dark green, and a tick once the phone is in the cart — the tick is the
/// confirmation, so nothing else has to interrupt the browse.
class IconAddToCartButton extends StatelessWidget {
  final bool inCart;
  final VoidCallback onTap;
  final double size;

  const IconAddToCartButton({
    super.key,
    required this.inCart,
    required this.onTap,
    this.size = 36,
  });

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    return AnimatedContainer(
      duration: motionOf(context, Motion.micro),
      curve: Motion.enter,
      decoration: BoxDecoration(
        color: inCart ? IconPalette.accent : d.primary,
        borderRadius: BorderRadius.circular(IconRadius.sm + 2),
      ),
      child: Material(
        color: AppColors.transparent,
        borderRadius: BorderRadius.circular(IconRadius.sm + 2),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            AppHaptics.light();
            onTap();
          },
          child: SizedBox(
            width: size,
            height: size,
            child: AnimatedSwitcher(
              duration: motionOf(context, Motion.micro),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: Icon(
                inCart ? Icons.check_rounded : Icons.add_shopping_cart_rounded,
                key: ValueKey(inCart),
                size: inCart ? 20 : 18,
                color: inCart ? IconPalette.onAccent : AppColors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A two-column product grid, as a sliver.
///
/// Both the home screen's sections and the full listing use this, so a card is
/// the same size and the same distance from its neighbours everywhere.
class IconProductGrid extends StatelessWidget {
  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final EdgeInsetsGeometry padding;

  const IconProductGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.padding = const EdgeInsets.symmetric(horizontal: IconSpace.screen),
  });

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: padding,
      sliver: SliverGrid(
        gridDelegate: _delegate(context),
        delegate: SliverChildBuilderDelegate(
          itemBuilder,
          childCount: itemCount,
        ),
      ),
    );
  }

  /// Two columns on a phone, three once the window is wide enough for them to
  /// stay a comfortable width — a tablet or a landscape phone then shows more
  /// of the catalogue instead of two very wide cards.
  static SliverGridDelegate _delegate(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 700 ? 4 : (width >= 520 ? 3 : 2);
    // A taller card when the text is scaled up, so two lines of product name
    // and a price still fit instead of overflowing.
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns,
      mainAxisSpacing: IconSpace.grid,
      crossAxisSpacing: IconSpace.grid,
      mainAxisExtent: IconProductCard.gridExtent + (scale - 1).clamp(0, 1) * 70,
    );
  }
}

/// A horizontally scrolling row of product cards, for a home-screen section.
///
/// The card keeps the grid's width so a phone looks the same in a rail as it
/// does in the grid below it.
class IconProductRail extends StatelessWidget {
  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;

  const IconProductRail({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    // Same width a grid card would get, so the two read as one catalogue.
    final cardWidth = ((width - IconSpace.screen * 2 - IconSpace.grid) / 2)
        .clamp(140.0, 200.0);
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return SizedBox(
      height: IconProductCard.gridExtent + (scale - 1).clamp(0, 1) * 70,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: IconSpace.screen),
        itemCount: itemCount,
        clipBehavior: Clip.none,
        separatorBuilder: (_, _) => const SizedBox(width: IconSpace.grid),
        itemBuilder: (context, i) =>
            SizedBox(width: cardWidth, child: itemBuilder(context, i)),
      ),
    );
  }
}
