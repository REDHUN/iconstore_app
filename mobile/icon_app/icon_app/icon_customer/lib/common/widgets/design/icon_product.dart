import 'package:flutter/material.dart';

import '../../../core/colors/app_colors.dart';
import '../../../core/design.dart';
import '../../../core/format.dart';
import '../../../core/motion.dart';
import '../animations/animated_favourite_button.dart';
import '../common.dart' show AppHaptics, NetImage;
import 'icon_primitives.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Product presentation: reusable card styles, rail, and responsive grid.
/// ─────────────────────────────────────────────────────────────────────────────

enum IconProductCardStyle {
  standard,
  compact,
  discount,
  premium,
  horizontal,
  featured,
  video;

  static IconProductCardStyle fromString(String? raw) => switch (raw) {
    'compact' => IconProductCardStyle.compact,
    'discount' => IconProductCardStyle.discount,
    'premium' => IconProductCardStyle.premium,
    'horizontal' => IconProductCardStyle.horizontal,
    'featured' => IconProductCardStyle.featured,
    'video' => IconProductCardStyle.video,
    _ => IconProductCardStyle.standard,
  };
}

/// One phone, as the catalogue and the marketplace both show it.
///
/// Built from the `/shop/products` and `/home` card payload, so the Store,
/// dynamic home sections, and Marketplace share one card family with consistent
/// proportions and zero duplicated card implementations.
class IconProductCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final IconProductCardStyle style;
  final VoidCallback? onTap;
  final bool wishlisted;
  final ValueChanged<bool>? onWishlist;
  final Widget? action;
  final bool coverImage;
  final String? footnote;
  final Object? heroTag;
  final String? videoDuration;
  final VoidCallback? onPlayVideo;

  const IconProductCard({
    super.key,
    required this.product,
    this.style = IconProductCardStyle.standard,
    this.onTap,
    this.wishlisted = false,
    this.onWishlist,
    this.action,
    this.coverImage = false,
    this.footnote,
    this.heroTag,
    this.videoDuration,
    this.onPlayVideo,
  });

  /// Consistent main-axis height per card style for grids and horizontal rails.
  static double heightForStyle(IconProductCardStyle style) => switch (style) {
    IconProductCardStyle.compact => 258.0,
    IconProductCardStyle.horizontal => 138.0,
    IconProductCardStyle.featured => 156.0,
    IconProductCardStyle.premium => 306.0,
    IconProductCardStyle.discount => 298.0,
    IconProductCardStyle.video => 282.0,
    IconProductCardStyle.standard => IconSize.productCard,
  };

  /// Backward-compatible alias for the default vertical grid extent.
  static const gridExtent = IconSize.productCard;

  String _metaLine(Map<String, dynamic> p) {
    final parts = <String>[];
    final phoneTypeLabel = _str(p['phone_type_label']);
    final storage = _str(p['storage']);
    final ram = _str(p['ram']);
    final condition = _str(p['condition_label'] ?? p['grade']);
    final battery = _num(p['battery_health']);
    final warranty = _num(p['warranty_months']);

    if (phoneTypeLabel != null) parts.add(phoneTypeLabel);
    if (ram != null && storage != null) {
      parts.add('$ram · $storage');
    } else if (storage != null) {
      parts.add(storage);
    } else if (ram != null) {
      parts.add(ram);
    }
    if (condition != null && condition != phoneTypeLabel) {
      parts.add(condition);
    }
    if (battery > 0) parts.add('${battery.toInt()}% bat');
    if (warranty > 0 && style != IconProductCardStyle.compact) {
      parts.add('${warranty.toInt()}M warranty');
    }
    return parts.join(' · ');
  }

  static String? _str(Object? v) {
    if (v == null) return null;
    final s = '$v'.trim();
    return (s.isEmpty || s == 'null' || s == 'false') ? null : s;
  }

  static num _num(Object? v) => v is num ? v : (num.tryParse('$v') ?? 0);

  @override
  Widget build(BuildContext context) {
    if (style == IconProductCardStyle.horizontal ||
        style == IconProductCardStyle.featured) {
      return _buildHorizontal(context);
    }
    return _buildVertical(context);
  }

  Widget _buildVertical(BuildContext context) {
    final d = IconDesign.of(context);
    final p = product;

    final price = _num(p['price']);
    final was = _num(p['new_price'] ?? p['was_price']);
    final saving = _num(p['saving_pct']);
    final savingsAmount = _num(p['savings_amount']) > 0
        ? _num(p['savings_amount'])
        : (was > price ? was - price : 0);
    final rating = _num(p['rating']);
    final ratingCount = _num(p['rating_count']);
    final inStock = p['in_stock'] != false;
    final promoLabel = _str(p['promo_label']);
    final meta = _metaLine(p);

    final isPremium = style == IconProductCardStyle.premium;
    final isDiscount = style == IconProductCardStyle.discount;
    final isVideo = style == IconProductCardStyle.video;

    return IconCard(
      onTap: onTap,
      borderColor: isPremium ? d.primary.withValues(alpha: 0.25) : d.border,
      padding: EdgeInsets.all(
        style == IconProductCardStyle.compact ? IconSpace.xs + 2 : IconSpace.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: IconImagePanel(
              padding: EdgeInsets.all(isVideo ? 0 : 6),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: LayoutBuilder(
                      builder: (_, c) => _maybeHero(
                        NetImage(
                          p['image'] as String?,
                          height: c.maxHeight,
                          fit: (coverImage || isVideo)
                              ? BoxFit.cover
                              : BoxFit.contain,
                          bleed: coverImage || isVideo,
                        ),
                      ),
                    ),
                  ),
                  if (isVideo)
                    Positioned.fill(
                      child: GestureDetector(
                        onTap: onPlayVideo ?? onTap,
                        child: Center(
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.88),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              color: AppColors.white,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (videoDuration != null && isVideo)
                    Positioned(
                      right: 6,
                      bottom: 6,
                      child: IconBadge.primary(videoDuration!),
                    ),
                  if (saving > 0 && !isVideo)
                    Positioned(
                      left: 0,
                      top: 0,
                      child: IconBadge.accent('${saving.toInt()}% off'),
                    )
                  else if (promoLabel != null && !isVideo)
                    Positioned(
                      left: 0,
                      top: 0,
                      child: IconBadge.primary(promoLabel),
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
                  if (!inStock)
                    Positioned(
                      left: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.errorSoft,
                          borderRadius: BorderRadius.circular(IconRadius.sm),
                        ),
                        child: Text(
                          'Out of stock',
                          style: IconType.badge.copyWith(
                            fontSize: 10,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: IconSpace.sm),

          // Name: fixed 2-line height keeps row baselines aligned across cards
          SizedBox(
            height:
                MediaQuery.textScalerOf(
                  context,
                ).scale(IconType.product.fontSize!) *
                IconType.product.height! *
                2,
            child: Text(
              '${p['name'] ?? ''}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: IconType.product.copyWith(
                fontSize: style == IconProductCardStyle.compact ? 13.5 : 14,
              ),
            ),
          ),

          if (meta.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              meta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: IconType.caption.copyWith(fontSize: 11.5),
            ),
          ],

          if (rating > 0) ...[
            const SizedBox(height: 3),
            Row(
              children: [
                Icon(Icons.star_rounded, size: 13, color: AppColors.warning),
                const SizedBox(width: 2),
                Text(
                  ratingCount > 0
                      ? '${rating.toStringAsFixed(1)} (${ratingCount.toInt()})'
                      : rating.toStringAsFixed(1),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: IconType.caption.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: d.textPrimary,
                  ),
                ),
              ],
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

          if (isDiscount && savingsAmount > 0) ...[
            Text(
              'Save ${inr(savingsAmount)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: IconType.badge.copyWith(
                fontSize: 11,
                color: AppColors.success,
              ),
            ),
            const SizedBox(height: 2),
          ],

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
                      style: IconType.price.copyWith(
                        fontSize: style == IconProductCardStyle.compact
                            ? 16
                            : 17,
                      ),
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

  Widget _buildHorizontal(BuildContext context) {
    final d = IconDesign.of(context);
    final p = product;
    final price = _num(p['price']);
    final was = _num(p['new_price'] ?? p['was_price']);
    final saving = _num(p['saving_pct']);
    final savingsAmount = _num(p['savings_amount']) > 0
        ? _num(p['savings_amount'])
        : (was > price ? was - price : 0);
    final promoLabel = _str(p['promo_label']);
    final meta = _metaLine(p);
    final isFeatured = style == IconProductCardStyle.featured;

    return IconCard(
      onTap: onTap,
      borderColor: isFeatured ? d.primary.withValues(alpha: 0.28) : d.border,
      color: isFeatured
          ? AppColors.primarySoft.withValues(alpha: 0.45)
          : d.card,
      padding: const EdgeInsets.all(IconSpace.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: isFeatured ? 108 : 94,
            height: isFeatured ? 116 : 98,
            child: IconImagePanel(
              padding: const EdgeInsets.all(6),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: _maybeHero(
                      NetImage(
                        p['image'] as String?,
                        height: isFeatured ? 104 : 86,
                        fit: coverImage ? BoxFit.cover : BoxFit.contain,
                        bleed: coverImage,
                      ),
                    ),
                  ),
                  if (saving > 0)
                    Positioned(
                      left: 0,
                      top: 0,
                      child: IconBadge.accent('${saving.toInt()}% off'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: IconSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (promoLabel != null) ...[
                  IconBadge.primary(promoLabel),
                  const SizedBox(height: 4),
                ],
                Text(
                  '${p['name'] ?? ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: IconType.product.copyWith(fontSize: 15),
                ),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: IconType.caption.copyWith(fontSize: 12),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        children: [
                          Text(
                            inr(price),
                            style: IconType.price.copyWith(fontSize: 18),
                          ),
                          if (was > price)
                            Text(inr(was), style: IconType.priceWas),
                          if (savingsAmount > 0)
                            Text(
                              'Save ${inr(savingsAmount)}',
                              style: IconType.badge.copyWith(
                                color: AppColors.success,
                              ),
                            ),
                        ],
                      ),
                    ),
                    ?action,
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _maybeHero(Widget child) =>
      heroTag == null ? child : Hero(tag: heroTag!, child: child);
}

/// The square add-to-cart control on a product card.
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

/// A responsive product grid, as a sliver.
class IconProductGrid extends StatelessWidget {
  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final EdgeInsetsGeometry padding;
  final int? columns;
  final IconProductCardStyle cardStyle;

  const IconProductGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.padding = const EdgeInsets.symmetric(horizontal: IconSpace.screen),
    this.columns,
    this.cardStyle = IconProductCardStyle.standard,
  });

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: padding,
      sliver: SliverGrid(
        gridDelegate: _delegate(
          context,
          columns: columns,
          cardStyle: cardStyle,
        ),
        delegate: SliverChildBuilderDelegate(
          itemBuilder,
          childCount: itemCount,
        ),
      ),
    );
  }

  static SliverGridDelegate _delegate(
    BuildContext context, {
    int? columns,
    IconProductCardStyle cardStyle = IconProductCardStyle.standard,
  }) {
    final width = MediaQuery.sizeOf(context).width;
    final defaultCols = width >= 700 ? 4 : (width >= 520 ? 3 : 2);
    final cols = columns != null ? columns.clamp(1, 4) : defaultCols;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final baseHeight = IconProductCard.heightForStyle(cardStyle);
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: cols,
      mainAxisSpacing: IconSpace.grid,
      crossAxisSpacing: IconSpace.grid,
      mainAxisExtent: baseHeight + (scale - 1).clamp(0, 1) * 70,
    );
  }
}

/// A horizontally scrolling row of product cards for a home-screen section.
class IconProductRail extends StatelessWidget {
  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final IconProductCardStyle cardStyle;
  final double? cardWidth;

  const IconProductRail({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.cardStyle = IconProductCardStyle.standard,
    this.cardWidth,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    // Slight peek of the next card when default width is used
    final defaultWidth =
        ((width - IconSpace.screen * 2 - IconSpace.grid) / 2.08).clamp(
          144.0,
          200.0,
        );
    final resolvedWidth = (cardWidth != null && cardWidth! > 0)
        ? cardWidth!.clamp(132.0, 320.0)
        : defaultWidth;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final baseHeight = IconProductCard.heightForStyle(cardStyle);

    return SizedBox(
      height: baseHeight + (scale - 1).clamp(0, 1) * 70,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: IconSpace.screen),
        itemCount: itemCount,
        clipBehavior: Clip.none,
        separatorBuilder: (_, _) => const SizedBox(width: IconSpace.grid),
        itemBuilder: (context, i) =>
            SizedBox(width: resolvedWidth, child: itemBuilder(context, i)),
      ),
    );
  }
}
