import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart' show NetImage;
import '../../../common/widgets/design/icon_primitives.dart';
import '../../../core/design.dart';
import '../../../core/format.dart';
import '../models/home_layout_model.dart';

/// Compact numbered list of top-selling or ranked devices.
///
/// Displays ranking position, small thumbnail, product name, storage &
/// condition metadata, right-aligned price, optional discount, and subtle
/// hairline separators.
class RankedProductListSection extends StatelessWidget {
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

  static String? _str(Object? v) {
    if (v == null) return null;
    final s = '$v'.trim();
    return (s.isEmpty || s == 'null' || s == 'false') ? null : s;
  }

  static num _num(Object? v) => v is num ? v : (num.tryParse('$v') ?? 0);

  @override
  Widget build(BuildContext context) {
    final products = section.products;
    if (products.isEmpty) return const SizedBox.shrink();

    final d = IconDesign.of(context);
    final cfg = section.config;
    final count = products.length.clamp(0, cfg.limit);
    final scope = 'ranked-${section.id}';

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
          child: Container(
            decoration: BoxDecoration(
              color: d.card,
              borderRadius: BorderRadius.circular(IconRadius.xl),
              border: Border.all(color: d.border),
            ),
            child: Column(
              children: [
                for (var i = 0; i < count; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: IconSpace.md,
                      endIndent: IconSpace.md,
                      color: d.border,
                    ),
                  _RankedProductRow(
                    rank: (products[i]['rank'] as int?) ?? (i + 1),
                    showRank: cfg.showRanking,
                    showDiscount: cfg.showDiscount,
                    product: products[i],
                    heroScope: scope,
                    onTap: () => onProductTap(products[i], scope),
                  ),
                ],
              ],
            ),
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
    final d = IconDesign.of(context);
    final pid = product['id'];
    final name = '${product['name'] ?? ''}'.trim();
    final image = RankedProductListSection._str(product['image']);
    final storage = RankedProductListSection._str(product['storage']);
    final condition =
        RankedProductListSection._str(product['condition_label']) ??
        RankedProductListSection._str(product['phone_type_label']);
    final meta = [?storage, ?condition].join(' · ');
    final price = RankedProductListSection._num(product['price']);
    final saving = RankedProductListSection._num(product['saving_pct']);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(IconRadius.xl),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: IconSpace.md,
          vertical: IconSpace.sm + 2,
        ),
        child: Row(
          children: [
            if (showRank) ...[
              SizedBox(
                width: 22,
                child: Text(
                  '$rank',
                  textAlign: TextAlign.center,
                  style: IconType.title.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: rank <= 3 ? d.primary : d.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: IconSpace.sm),
            ],
            Container(
              width: 52,
              height: 52,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: d.imageBackground,
                borderRadius: BorderRadius.circular(IconRadius.md),
              ),
              child: pid is int
                  ? Hero(
                      tag: 'product-image-$heroScope-$pid',
                      child: NetImage(image, height: 42),
                    )
                  : NetImage(image, height: 42),
            ),
            const SizedBox(width: IconSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: IconType.product.copyWith(fontSize: 14),
                  ),
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: IconType.caption.copyWith(fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: IconSpace.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  inr(price),
                  style: IconType.price.copyWith(fontSize: 15.5),
                ),
                if (showDiscount && saving > 0) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${saving.toInt()}% off',
                    style: IconType.badge.copyWith(
                      fontSize: 11,
                      color: d.primary,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
