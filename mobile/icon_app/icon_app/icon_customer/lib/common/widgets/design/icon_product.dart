import 'package:flutter/material.dart';

import '../../../core/colors/legacy_colors.dart';
import '../../../core/design.dart';
import '../../../core/format.dart';
import '../../../core/motion.dart';
import '../../../core/product_condition.dart';
import '../animations/animated_favourite_button.dart';
import '../common.dart' show AppHaptics, NetImage;
import 'icon_primitives.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Product presentation: reusable card styles, rail, and responsive grid.
/// ─────────────────────────────────────────────────────────────────────────────

/// The painted diameter of the wishlist heart on a product card.
const double _kHeartSize = 32.0;

/// Half the difference between the heart's paint and its touch area.
const double _kHeartTapInset = (IconSize.minTap - _kHeartSize) / 2;

/// The strip along the top of the photo that the discount badge and the heart
/// sit in.
///
/// The photo starts below it rather than behind it. Product shots are supplied
/// by the catalogue and some of them fill their frame edge to edge, so an
/// overlay laid straight on top landed on the phone itself — the badge reading
/// over a screenshot of a home screen. Giving the overlays a lane of their own
/// costs every card the same sliver of photo, which is the point: the photos
/// stay the same size as each other.
const double _kOverlayLane = 22.0;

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

  /// Consistent main-axis height per card style for grids and horizontal rails,
  /// at normal text size. Use [extentFor] to lay a card out; this is its base.
  static double heightForStyle(IconProductCardStyle style) => switch (style) {
    IconProductCardStyle.compact => 242.0,
    IconProductCardStyle.horizontal => 128.0,
    IconProductCardStyle.featured => 142.0,
    IconProductCardStyle.premium => 276.0,
    IconProductCardStyle.discount => 266.0,
    IconProductCardStyle.video => 266.0,
    IconProductCardStyle.standard => IconSize.productCard,
  };

  /// The sizes [_buildVertical] actually sets, so the arithmetic below tracks
  /// the layout rather than the type scale's defaults.
  static double _nameSize(IconProductCardStyle s) =>
      s == IconProductCardStyle.compact ? 13.5 : 15.0;
  static double _priceSize(IconProductCardStyle s) =>
      s == IconProductCardStyle.compact ? 16.5 : 18.0;

  /// The height of everything under the photograph, at [scaler].
  ///
  /// Measured from the rows [_buildVertical] lays out — the name on two lines,
  /// the condition chip, the colour dots, the rating, the footnote and the two
  /// prices — rather than guessed as a fraction of the card, so the figure
  /// follows the font and the platform text-size setting instead of drifting
  /// from them. The fixed gaps and the rating glyph do not scale and are added
  /// flat.
  ///
  /// Every optional row is counted. A card with no rating then carries a little
  /// slack rather than a photo bigger than its neighbour's — the photo panel
  /// being the one thing that has to stay the same size down a grid.
  ///
  /// It is a deliberate over-estimate: every optional row is counted even
  /// though most cards carry only some of them, so the figure is a ceiling on
  /// what the type can need. That is what makes the direction of the error
  /// safe. The photo panel is an [Expanded], so an over-estimate leaves it a
  /// little *more* room as the text grows, where an under-estimate would take
  /// the difference out of the picture.
  static double _typeBlock(TextScaler scaler, IconProductCardStyle style) {
    double text(double size, double height, {double lines = 1}) =>
        scaler.scale(size) * height * lines;

    return IconSpace
            .sm // gap under the photo
            +
        text(_nameSize(style), 1.3, lines: 2) // the phone's name
        +
        5 +
        text(11, 1.2) +
        5 // condition chip, and its padding
        +
        5 +
        _ColourSwatches
            ._size // the colour dots; they do not scale with text
            +
        3 +
        text(11, 1.35) // rating
        +
        2 +
        text(11.5, 1.3) // footnote
        +
        IconSpace.xs +
        text(_priceSize(style), 1.2) // the selling price
        +
        text(12, 1.2); // what it was
  }

  /// The height a card of [style] needs at the text scale in [context].
  ///
  /// The photo panel is an [Expanded] inside the card, so anything the type
  /// needs and does not get comes out of the picture: at a large text setting
  /// the product shots quietly shrank, by different amounts in different
  /// sections, and the one thing a grid of phones needs is for the phones to
  /// be the same size. The card now grows by at least what its type grew by,
  /// so the photograph never shrinks as the text gets bigger. It can end up
  /// slightly larger — see [_typeBlock] on why the estimate errs that way on
  /// purpose.
  ///
  /// Making every photo *identical*, rather than merely stable, needs the panel
  /// to be a fixed height instead of an [Expanded]. That is a change to how the
  /// card is built rather than to how it is measured, and it is not made here.
  ///
  /// This replaces `baseHeight + (scale - 1).clamp(0, 1) * 70`, which was
  /// written out by hand in four places, with two different constants, neither
  /// of them derivable from anything.
  static double extentFor(BuildContext context, IconProductCardStyle style) {
    final base = heightForStyle(style);
    if (style == IconProductCardStyle.horizontal ||
        style == IconProductCardStyle.featured) {
      return base;
    }
    final grown =
        _typeBlock(MediaQuery.textScalerOf(context), style) -
        _typeBlock(TextScaler.noScaling, style);
    // Capped at the design height: past roughly 2x the card is mostly words,
    // and a grid of them scrolls worse than it reads.
    return base + grown.clamp(0.0, base);
  }

  /// Backward-compatible alias for the default vertical grid extent.
  static const gridExtent = IconSize.productCard;

  /// The phone-type / condition badge shown on the card ("Brand New",
  /// "iCON Renewed", "Pre-Owned", or a marketplace listing's own condition).
  /// The words come from the server, never from this file.
  String? _conditionTag(Map<String, dynamic> p) =>
      _str(p['phone_type_label']) ?? _str(p['condition_label'] ?? p['grade']);

  static String? _str(Object? v) {
    if (v == null) return null;
    final s = '$v'.trim();
    return (s.isEmpty || s == 'null' || s == 'false') ? null : s;
  }

  /// The colours the phone can be bought in, as the API sends them.
  ///
  /// Only the ones in stock arrive here, so the row is a promise the product
  /// page can keep. A colour with no hex still counts: it is drawn as a
  /// neutral swatch rather than dropped, so the number of dots stays honest.
  static List<_Swatch> _colours(Map<String, dynamic> p) {
    final raw = p['colors'];
    if (raw is! List) return const [];
    final out = <_Swatch>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      final name = _str(entry['name']) ?? '';
      if (name.isEmpty) continue;
      out.add(_Swatch(name: name, color: _hex(_str(entry['color']))));
    }
    return out;
  }

  /// `#rrggbb` as sent by Odoo's colour attribute, or null when unusable.
  static Color? _hex(String? value) {
    if (value == null) return null;
    final digits = value.replaceFirst('#', '').trim();
    if (digits.length != 6 && digits.length != 8) return null;
    final parsed = int.tryParse(digits, radix: 16);
    if (parsed == null) return null;
    return Color(digits.length == 6 ? 0xff000000 | parsed : parsed);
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
    final rating = _num(p['rating']);
    final ratingCount = _num(p['rating_count']);
    final inStock = p['in_stock'] != false;
    final promoLabel = _str(p['promo_label']);
    final tag = _conditionTag(p);
    final colors = _colours(p);

    final isPremium = style == IconProductCardStyle.premium;
    final isVideo = style == IconProductCardStyle.video;

    /// Whether anything sits in the lane along the top of the photo.
    final hasTopOverlay =
        saving > 0 || promoLabel != null || onWishlist != null;

    return IconCard(
      onTap: onTap,
      borderColor: isPremium ? d.primary.withValues(alpha: 0.25) : d.border,
      padding: EdgeInsets.all(
        style == IconProductCardStyle.compact ? IconSpace.sm : 10,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: IconImagePanel(
              radius: IconRadius.lg,
              color: LegacyColors.transparent,
              padding: EdgeInsets.all(isVideo ? 0 : 6),
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    // A full-bleed photo keeps the whole panel; a product shot
                    // on white starts below the overlay lane.
                    top: (coverImage || isVideo || !hasTopOverlay)
                        ? 0
                        : _kOverlayLane,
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
                              color: LegacyColors.primary.withValues(
                                alpha: 0.88,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              color: LegacyColors.white,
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
                      left: -2,
                      top: -2,
                      child: IconBadge.accent('${saving.toInt()}% off'),
                    )
                  else if (promoLabel != null && !isVideo)
                    Positioned(
                      left: -2,
                      top: -2,
                      child: IconBadge.primary(promoLabel),
                    ),
                  if (onWishlist != null)
                    Positioned(
                      // The heart paints 32 and accepts a tap across
                      // [IconSize.minTap]; the extra hit area overflows
                      // symmetrically, so the anchor moves out by half of it
                      // to leave the visible circle where it has always been.
                      right: -2 - _kHeartTapInset,
                      top: -2 - _kHeartTapInset,
                      child: AnimatedFavouriteButton(
                        value: wishlisted,
                        size: _kHeartSize,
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
                          color: LegacyColors.errorSoft,
                          borderRadius: BorderRadius.circular(IconRadius.sm),
                        ),
                        child: Text(
                          'Out of stock',
                          style: IconType.badge.copyWith(
                            color: LegacyColors.error,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: IconSpace.sm),

          Text(
            displayName(p['name']),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: IconType.title.copyWith(
              fontSize: style == IconProductCardStyle.compact ? 13.5 : 15,
            ),
          ),

          if (tag != null) ...[
            const SizedBox(height: 5),
            // The condition the phone is sold in, on a line of its own. The
            // storage used to share this row; it is read on the product page
            // now, where it is picked, so the card is not quoting one variant's
            // size for a phone sold in several. Flexible keeps a long label
            // ellipsising inside the card rather than overflowing it.
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [Flexible(child: _conditionChip(d, tag))],
            ),
          ],

          if (colors.isNotEmpty) ...[
            const SizedBox(height: 5),
            _ColourSwatches(colors: colors),
          ],

          if (rating > 0) ...[
            const SizedBox(height: 3),
            Row(
              children: [
                Icon(Icons.star_rounded, size: 13, color: LegacyColors.warning),
                const SizedBox(width: 2),
                // Flexible, because "4.6 (1,248)" at a large text setting is
                // wider than a card in a two-up grid. Without it the row
                // overflowed its own card rather than ellipsising.
                Flexible(
                  child: Text(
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

          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // The selling price shrinks to fit rather than
                    // ellipsising: "₹1,29,999" clipped to "₹1,29,9…" is worse
                    // than the same figure a point smaller.
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          inr(price),
                          maxLines: 1,
                          softWrap: false,
                          style: IconType.price.copyWith(
                            fontSize: style == IconProductCardStyle.compact
                                ? 16.5
                                : 18,
                          ),
                        ),
                      ),
                    ),
                    if (was > price)
                      Text(
                        inr(was),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: IconType.priceWas.copyWith(
                          fontSize: 12,
                          color: d.textSecondary,
                          decorationColor: d.textSecondary,
                        ),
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
    final promoLabel = _str(p['promo_label']);
    final tag = _conditionTag(p);
    final isFeatured = style == IconProductCardStyle.featured;

    return IconCard(
      onTap: onTap,
      borderColor: isFeatured ? d.primary.withValues(alpha: 0.28) : d.border,
      color: isFeatured
          ? LegacyColors.primarySoft.withValues(alpha: 0.45)
          : d.card,
      padding: const EdgeInsets.all(IconSpace.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: isFeatured ? 108 : 94,
            height: isFeatured ? 116 : 98,
            child: IconImagePanel(
              color: LegacyColors.transparent,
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
                  displayName(p['name']),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: IconType.product.copyWith(fontSize: 15),
                ),
                if (tag != null) ...[
                  const SizedBox(height: 4),
                  _conditionChip(d, tag, verticalPadding: 2),
                ],
                const SizedBox(height: 6),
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

  /// The condition chip, in the one colour pair that condition owns.
  ///
  /// [ProductCondition] decides which, from `phone_type` where the payload has
  /// it. The three pairs differ in lightness as well as in hue, so they are
  /// still told apart where colour is not.
  Widget _conditionChip(
    IconDesign d,
    String tag, {
    double verticalPadding = 2.5,
  }) {
    final condition = ProductCondition.of(product);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7, vertical: verticalPadding),
      decoration: BoxDecoration(
        color: condition.chipBackground,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        tag,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: IconType.badge.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: condition.chipForeground,
        ),
      ),
    );
  }

  Widget _maybeHero(Widget child) =>
      heroTag == null ? child : Hero(tag: heroTag!, child: child);
}

/// One colour a phone is available in: its name, and its swatch if Odoo has one.
@immutable
class _Swatch {
  final String name;
  final Color? color;

  const _Swatch({required this.name, this.color});
}

/// The colours a phone can be bought in, as a row of dots.
///
/// A card's job is to say "it comes in these" at a glance, not to be a picker:
/// the dots are not tappable, and the colour is chosen on the product page
/// where the price and stock for each one are known. Past [_maxDots] the rest
/// are counted rather than drawn, so the row never pushes the price off a
/// narrow card.
class _ColourSwatches extends StatelessWidget {
  final List<_Swatch> colors;

  const _ColourSwatches({required this.colors});

  // Four dots rather than five: at this size five plus a "+N" would fill the
  // whole width of the narrowest grid card.
  static const _maxDots = 4;
  static const _size = 20.0;
  static const _gap = 6.0;

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final shown = colors.take(_maxDots).toList();
    final extra = colors.length - shown.length;
    return Semantics(
      label: colors.length == 1
          ? 'Available in ${colors.first.name}'
          : 'Available in ${colors.length} colours: '
                '${colors.map((c) => c.name).join(', ')}',
      excludeSemantics: true,
      child: Row(
        children: [
          for (final swatch in shown) ...[
            Container(
              width: _size,
              height: _size,
              decoration: BoxDecoration(
                // A phone with no hex on its colour still gets a dot, drawn in
                // the card's own border colour so it reads as "a colour we
                // have not got a chip for" rather than as black.
                color: swatch.color ?? d.border,
                shape: BoxShape.circle,
                // White and silver are all but invisible on a white card, so
                // every dot carries a hairline ring rather than only the pale
                // ones -- a ring that comes and goes by colour makes a row of
                // dots look misaligned.
                border: Border.all(color: d.border, width: 1),
              ),
            ),
            const SizedBox(width: _gap),
          ],
          if (extra > 0)
            Text(
              '+$extra',
              style: IconType.caption.copyWith(
                fontSize: 11.5,
                color: d.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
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
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final painted = AnimatedContainer(
      duration: motionOf(context, Motion.micro),
      curve: Motion.enter,
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: inCart ? IconPalette.accent : d.primary,
        borderRadius: BorderRadius.circular(IconRadius.md),
      ),
      child: AnimatedSwitcher(
        duration: motionOf(context, Motion.micro),
        transitionBuilder: (child, anim) =>
            ScaleTransition(scale: anim, child: child),
        child: Icon(
          inCart ? Icons.check_rounded : Icons.shopping_cart_outlined,
          key: ValueKey(inCart),
          size: inCart ? 19 : 17,
          color: inCart ? IconPalette.onAccent : d.onPrimary,
        ),
      ),
    );

    // The button is painted at [size] but accepts a tap across
    // [IconSize.minTap]: the ink response is the larger box and the decoration
    // is its centred child, so the card's layout is unchanged and the finger
    // still gets Android's minimum.
    return Semantics(
      button: true,
      label: inCart ? 'In cart' : 'Add to cart',
      child: IconMinTapTarget(
        size: size,
        borderRadius: BorderRadius.circular(IconRadius.md),
        onTap: () {
          AppHaptics.light();
          onTap();
        },
        child: painted,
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
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: cols,
      mainAxisSpacing: IconSpace.grid,
      crossAxisSpacing: IconSpace.grid,
      mainAxisExtent: IconProductCard.extentFor(context, cardStyle),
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
    return SizedBox(
      height: IconProductCard.extentFor(context, cardStyle),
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
