import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart' show NetImage;
import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../models/home_layout_model.dart';

/// Best sellers: a numbered list of the phones that sell, with All / iPhone /
/// Android above it.
///
/// The tabs are derived from the brands the server actually sent rather than
/// written here, and they only appear when there is something in both groups:
/// a tab that filters a five-phone list down to five phones is a control that
/// does nothing.
class RankedProductListSection extends StatefulWidget {
  final HomeSectionModel section;
  final void Function(Map<String, dynamic> product, String heroScope)
  onProductTap;
  final ValueChanged<NavActionModel> onAction;

  const RankedProductListSection({
    super.key,
    required this.section,
    required this.onProductTap,
    required this.onAction,
  });

  static String? str(Object? v) {
    if (v == null) return null;
    final s = '$v'.trim();
    return (s.isEmpty || s == 'null' || s == 'false') ? null : s;
  }

  static num num_(Object? v) => v is num ? v : (num.tryParse('$v') ?? 0);

  /// Whether a phone belongs on the iPhone tab. Apple is the only brand that
  /// is not Android, so one test settles both tabs.
  static bool isApple(Map<String, dynamic> p) {
    final brand = '${p['brand'] ?? ''}'.toLowerCase();
    if (brand.isNotEmpty) return brand.contains('apple');
    return '${p['name'] ?? ''}'.toLowerCase().contains('iphone');
  }

  @override
  State<RankedProductListSection> createState() =>
      _RankedProductListSectionState();
}

class _RankedProductListSectionState extends State<RankedProductListSection> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final all = widget.section.products;
    if (all.isEmpty) return const SizedBox.shrink();

    final cfg = widget.section.config;
    final scope = 'ranked-${widget.section.id}';

    final apple = all.where(RankedProductListSection.isApple).toList();
    final android = all
        .where((p) => !RankedProductListSection.isApple(p))
        .toList();
    final tabbed = apple.isNotEmpty && android.isNotEmpty;

    final shown = switch (tabbed ? _tab : 0) {
      1 => apple,
      2 => android,
      _ => all,
    };
    final count = shown.length.clamp(0, cfg.limit);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cfg.showHeader && (widget.section.title ?? '').isNotEmpty) ...[
          SectionHeader(
            title: widget.section.title!,
            subtitle: widget.section.subtitle,
            actionLabel: cfg.viewAllLabel,
            onAction: cfg.showViewAll && widget.section.action.type != 'none'
                ? () => widget.onAction(widget.section.action)
                : null,
          ),
          const SizedBox(height: AppSpacing.heading),
        ],
        if (tabbed) ...[
          Padding(
            padding: AppSpacing.pageH,
            child: AppTabBar(
              labels: const ['All', 'iPhone', 'Android'],
              selectedIndex: _tab,
              stretch: true,
              onChanged: (i) => setState(() => _tab = i),
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
        ],
        Padding(
          padding: AppSpacing.pageH,
          child: Column(
            children: [
              for (var i = 0; i < count; i++) ...[
                if (i > 0)
                  // Indented past the rank and the thumbnail so the rule
                  // starts where the names do and the column of numbers reads
                  // as one run down the list.
                  Divider(
                    height: AppSize.hairline,
                    thickness: AppSize.hairline,
                    color: colors.borderHairline,
                    indent:
                        (cfg.showRanking
                            ? AppSpacing.s24 + AppSpacing.s12
                            : 0) +
                        AppSize.thumb +
                        AppSpacing.s12,
                  ),
                _RankedProductRow(
                  rank: (shown[i]['rank'] as int?) ?? (i + 1),
                  showRank: cfg.showRanking,
                  showDiscount: cfg.showDiscount,
                  product: shown[i],
                  heroScope: scope,
                  onTap: () => widget.onProductTap(shown[i], scope),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _RankedProductRow extends StatelessWidget {
  final int rank;
  final bool showRank;
  final bool showDiscount;
  final Map<String, dynamic> product;
  final String heroScope;
  final VoidCallback onTap;

  const _RankedProductRow({
    required this.rank,
    required this.showRank,
    required this.showDiscount,
    required this.product,
    required this.heroScope,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final pid = product['id'];
    final name = displayName(product['name']);
    final image = RankedProductListSection.str(product['image']);
    final price = RankedProductListSection.num_(
      product['new_price'] ?? product['price'],
    );
    // `price` is the MRP the selling price is struck down from; it is only a
    // saving when it is actually above what the phone costs today.
    final mrp = RankedProductListSection.num_(product['price']);
    final hasMrp = mrp > price && price > 0;
    final saving = RankedProductListSection.num_(product['saving_pct']);
    final varies = ((product['variant_count'] ?? 1) as num) > 1;
    final rating = RankedProductListSection.num_(product['rating']);
    final ratingCount = RankedProductListSection.num_(product['rating_count']);
    final inStock = product['in_stock'] != false;

    return AppPressable(
      onTap: onTap,
      semanticLabel: [
        if (showRank) 'Number $rank',
        name,
        '${varies ? 'from ' : ''}${inr(price)}',
        if (showDiscount && saving > 0) '${saving.toInt()} percent off',
        if (rating > 0) '$rating out of 5',
        if (!inStock) 'Out of stock',
      ].join(', '),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (showRank) ...[
              _RankMedallion(rank: rank),
              const SizedBox(width: AppSpacing.s12),
            ],
            // The shot sits on a tile of its own: nearly every phone is cut
            // out on white, and without a ground behind it the image floats
            // off the row on a white page.
            Container(
              width: AppSize.thumb,
              height: AppSize.thumb,
              padding: const EdgeInsets.all(AppSpacing.s4),
              decoration: BoxDecoration(
                color: colors.surfaceMuted,
                borderRadius: AppRadius.smallR,
              ),
              child: Opacity(
                opacity: inStock ? 1 : 0.45,
                child: pid is int
                    ? Hero(
                        tag: 'product-image-$heroScope-$pid',
                        child: NetImage(image, height: AppSize.thumb),
                      )
                    : NetImage(image, height: AppSize.thumb),
              ),
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.productName,
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  ConditionLine.of(
                    product,
                    detail: RankedProductListSection.str(product['storage']),
                  ),
                  if (rating > 0) ...[
                    const SizedBox(height: AppSpacing.s4),
                    _RatingLine(rating: rating, count: ratingCount.toInt()),
                  ] else if (!inStock) ...[
                    const SizedBox(height: AppSpacing.s4),
                    Text(
                      'Out of stock',
                      style: text.caption.copyWith(color: colors.textTertiary),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (varies)
                  Text(
                    'From',
                    style: text.caption.copyWith(color: colors.textTertiary),
                  ),
                Text(inr(price), style: text.price),
                if (hasMrp) ...[
                  const SizedBox(height: AppSpacing.s4 / 2),
                  Text(
                    inr(mrp),
                    style: text.priceWas.copyWith(color: colors.textTertiary),
                  ),
                ],
                if (showDiscount && saving > 0) ...[
                  const SizedBox(height: AppSpacing.s4),
                  // The saving is the one number on the row that should stop a
                  // scan, so it is a filled chip rather than another line of
                  // type beside the price.
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.accentWash,
                      borderRadius: AppRadius.chipR,
                    ),
                    child: Text(
                      '${saving.toInt()}% off',
                      style: text.badge.copyWith(color: colors.accent),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(width: AppSpacing.s4),
            Icon(
              Icons.chevron_right_rounded,
              size: AppSize.icon,
              color: colors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}

/// The rank number, as a medallion.
///
/// The top three carry the accent — first filled, second and third washed —
/// and everything below them is a plain muted square. A list where every
/// number looks the same says nothing about which phone is actually winning.
class _RankMedallion extends StatelessWidget {
  final int rank;

  const _RankMedallion({required this.rank});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final podium = rank <= 3;

    return Container(
      width: AppSpacing.s24,
      height: AppSpacing.s32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: rank == 1
            ? colors.accent
            : (podium ? colors.accentWash : colors.surfaceMuted),
        borderRadius: AppRadius.smallR,
      ),
      child: Text(
        '$rank',
        style: text.badge.copyWith(
          color: rank == 1
              ? colors.onActionPrimary
              : (podium ? colors.accent : colors.textSecondary),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// A rating, drawn only when the server actually sent one.
class _RatingLine extends StatelessWidget {
  final num rating;
  final int count;

  const _RatingLine({required this.rating, required this.count});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final full = rating.floor();
    final half = rating - full >= 0.5;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++)
          Icon(
            i < full
                ? Icons.star_rounded
                : (i == full && half
                      ? Icons.star_half_rounded
                      : Icons.star_outline_rounded),
            size: AppSpacing.s12,
            color: i < full || (i == full && half)
                ? colors.accent
                : colors.border,
          ),
        const SizedBox(width: AppSpacing.s4),
        Text(
          count > 0 ? '${rating.toStringAsFixed(1)} ($count)' : '$rating',
          style: text.caption.copyWith(color: colors.textTertiary),
        ),
      ],
    );
  }
}
