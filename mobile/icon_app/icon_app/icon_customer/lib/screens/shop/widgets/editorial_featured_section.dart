import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart' show NetImage;
import '../../../common/widgets/design/icon_merchandising.dart';
import '../../../common/widgets/design/icon_primitives.dart';
import '../../../core/colors/app_colors.dart';
import '../../../core/design.dart';
import '../../../core/format.dart';
import '../models/home_layout_model.dart';

/// Editorial featured collection: one large hero phone card on top with two
/// smaller curated product cards underneath.
class EditorialFeaturedSection extends StatelessWidget {
  final HomeSectionModel section;
  final void Function(Map<String, dynamic> product, String heroScope)
  onProductTap;
  final ValueChanged<NavActionModel> onAction;

  const EditorialFeaturedSection({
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
    final scope = 'editorial-${section.id}';
    final heroProduct = products.first;
    final secondary = products.length > 1
        ? products.sublist(1, products.length.clamp(1, 3))
        : const <Map<String, dynamic>>[];

    final heroBg = iconHexColor(cfg.bgColor, AppColors.primarySoft);
    final heroFg = iconHexColor(cfg.textColor, d.textPrimary);
    final label = _str(cfg.editorialLabel) ?? 'CUSTOMER FAVOURITE';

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
          child: Column(
            children: [
              _EditorialHeroCard(
                label: label,
                product: heroProduct,
                bgColor: heroBg,
                textColor: heroFg,
                heroScope: scope,
                onTap: () => onProductTap(heroProduct, scope),
              ),
              if (secondary.isNotEmpty) ...[
                const SizedBox(height: IconSpace.sm + 2),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < secondary.length; i++) ...[
                        if (i > 0) const SizedBox(width: IconSpace.sm + 2),
                        Expanded(
                          child: _EditorialMiniCard(
                            product: secondary[i],
                            heroScope: scope,
                            onTap: () => onProductTap(secondary[i], scope),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _EditorialHeroCard extends StatelessWidget {
  final String label;
  final Map<String, dynamic> product;
  final Color bgColor;
  final Color textColor;
  final String heroScope;
  final VoidCallback onTap;

  const _EditorialHeroCard({
    required this.label,
    required this.product,
    required this.bgColor,
    required this.textColor,
    required this.heroScope,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final pid = product['id'];
    final name = '${product['name'] ?? ''}'.trim();
    final image = EditorialFeaturedSection._str(product['image']);
    final storage = EditorialFeaturedSection._str(product['storage']);
    final condition =
        EditorialFeaturedSection._str(product['condition_label']) ??
        EditorialFeaturedSection._str(product['phone_type_label']);
    final subtitle = [?storage, ?condition].join(' · ');
    final price = EditorialFeaturedSection._num(product['price']);
    final saving = EditorialFeaturedSection._num(product['saving_pct']);

    return IconPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(IconSpace.lg),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(IconRadius.xl),
          border: Border.all(color: d.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: d.accent,
                      borderRadius: BorderRadius.circular(IconRadius.sm),
                    ),
                    child: Text(
                      label.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: IconType.badge.copyWith(
                        fontSize: 10.5,
                        letterSpacing: 0.4,
                        color: AppColors.onAccent,
                      ),
                    ),
                  ),
                  const SizedBox(height: IconSpace.sm),
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: IconType.section.copyWith(
                      fontSize: 18,
                      color: textColor,
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: IconType.caption.copyWith(
                        color: textColor.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                  const SizedBox(height: IconSpace.sm + 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'From ${inr(price)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: IconType.price.copyWith(
                            fontSize: 17,
                            color: textColor,
                          ),
                        ),
                      ),
                      if (saving > 0) ...[
                        const SizedBox(width: IconSpace.sm),
                        Text(
                          '${saving.toInt()}% off',
                          style: IconType.badge.copyWith(color: d.primary),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: IconSpace.md),
            SizedBox(
              width: 96,
              height: 104,
              child: pid is int
                  ? Hero(
                      tag: 'product-image-$heroScope-$pid',
                      child: NetImage(image, height: 104),
                    )
                  : NetImage(image, height: 104),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditorialMiniCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final String heroScope;
  final VoidCallback onTap;

  const _EditorialMiniCard({
    required this.product,
    required this.heroScope,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final pid = product['id'];
    final name = '${product['name'] ?? ''}'.trim();
    final image = EditorialFeaturedSection._str(product['image']);
    final promo =
        EditorialFeaturedSection._str(product['promo_label']) ??
        EditorialFeaturedSection._str(product['condition_label']) ??
        EditorialFeaturedSection._str(product['phone_type_label']);
    final price = EditorialFeaturedSection._num(product['price']);

    return IconPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(IconSpace.md),
        decoration: BoxDecoration(
          color: d.imageBackground,
          borderRadius: BorderRadius.circular(IconRadius.xl),
          border: Border.all(color: d.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (promo != null) ...[
              Text(
                promo.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: IconType.badge.copyWith(
                  fontSize: 10,
                  letterSpacing: 0.4,
                  color: d.primary,
                ),
              ),
              const SizedBox(height: IconSpace.xs),
            ],
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: IconType.product.copyWith(fontSize: 13.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        inr(price),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: IconType.price.copyWith(fontSize: 15),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: IconSpace.xs),
                SizedBox(
                  width: 52,
                  height: 60,
                  child: pid is int
                      ? Hero(
                          tag: 'product-image-$heroScope-$pid',
                          child: NetImage(image, height: 60),
                        )
                      : NetImage(image, height: 60),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
