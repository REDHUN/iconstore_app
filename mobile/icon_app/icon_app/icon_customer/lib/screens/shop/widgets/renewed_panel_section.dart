import 'package:flutter/material.dart';

import '../../../state/wishlist_controller.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../models/home_layout_model.dart';
import 'renewed_explainer_sheet.dart';
import 'wishlist_card.dart';

/// The iCON Renewed panel: the store's own refurbished programme, explained
/// and then shown.
///
/// Everything it says comes from the section payload — the promises in
/// `items`, the cosmetic grades in `config.grades`, the certified count in
/// `total_products`. The warranty period in particular is never written here:
/// it has to agree with the product page, and the only way to be sure of that
/// is for neither screen to hold the number.
class RenewedPanelSection extends StatelessWidget {
  final HomeSectionModel section;
  final WishlistController wishlist;
  final void Function(Map<String, dynamic> product, String heroScope)
  onProductTap;
  final ValueChanged<NavActionModel> onAction;

  const RenewedPanelSection({
    super.key,
    required this.section,
    required this.wishlist,
    required this.onProductTap,
    required this.onAction,
  });

  static String? _str(Object? v) {
    if (v == null) return null;
    final s = '$v'.trim();
    return (s.isEmpty || s == 'null' || s == 'false') ? null : s;
  }

  List<RenewedBenefit> get _benefits => [
    for (final item in section.items)
      if (_str(item['title'] ?? item['label']) case final title?)
        RenewedBenefit(
          icon: TrustRow.glyphFor('${item['icon_name'] ?? item['icon'] ?? ''}'),
          title: title,
          detail: _str(item['subtitle'] ?? item['description']),
        ),
  ];

  List<RenewedGrade> get _grades {
    final raw = section.config.raw['grades'];
    if (raw is! List) return const [];
    return [
      for (final g in raw.whereType<Map>())
        if (_str(g['name'] ?? g['title']) case final name?)
          RenewedGrade(
            name: name,
            description: _str(g['description'] ?? g['subtitle']),
            imageUrl: _str(g['image_url'] ?? g['image']),
          ),
    ];
  }

  void _explain(BuildContext context) {
    showRenewedExplainer(
      context,
      title:
          _str(section.config.raw['explainer_title']) ??
          'What does iCON Renewed mean?',
      subtitle: section.subtitle,
      benefits: _benefits,
      grades: _grades,
      certifiedCount: section.totalProducts > 0 ? section.totalProducts : null,
      onShopRenewed: section.action.type != 'none'
          ? () => onAction(section.action)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final cfg = section.config;
    final products = section.products;
    final title = _str(section.title) ?? 'iCON Renewed';
    final eyebrow = _str(cfg.editorialLabel) ?? 'ICON RENEWED';
    final benefits = _benefits;
    final count = section.totalProducts;

    final screen = MediaQuery.sizeOf(context).width;
    // Two cards and a peek of the third, so the carousel says it scrolls.
    final cardWidth =
        ((screen - AppSpacing.page * 2 - AppSpacing.s16 * 2) / 2.3).clamp(
          132.0,
          200.0,
        );

    return Padding(
      padding: AppSpacing.pageH,
      child: AppCard(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Eyebrow(eyebrow),
                        const SizedBox(height: AppSpacing.s8),
                        Text(title, style: text.section),
                        const SizedBox(height: AppSpacing.s8),
                        TextAction(
                          label: 'What does Renewed mean?',
                          trailingIcon: Icons.info_outline_rounded,
                          onPressed: () => _explain(context),
                        ),
                      ],
                    ),
                  ),
                  const PixelMascot(size: 72),
                ],
              ),
            ),
            if (benefits.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s12),
              SizedBox(
                height: AppSize.minTap,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s16,
                  ),
                  itemCount: benefits.length,
                  clipBehavior: Clip.none,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.s8),
                  itemBuilder: (_, i) => AppFilterChip(
                    label: benefits[i].title,
                    icon: benefits[i].icon,
                  ),
                ),
              ),
            ],
            if (products.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s16),
              SizedBox(
                height: ProductCard.extentFor(context, cardWidth),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s16,
                  ),
                  itemCount: products.length.clamp(0, cfg.limit),
                  clipBehavior: Clip.none,
                  physics: const PageScrollPhysics(),
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.grid),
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
                          onTap: () => onProductTap(p, 'renewed-${section.id}'),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.s16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      count > 0
                          ? '$count certified ${count == 1 ? 'phone' : 'phones'}'
                          : 'Certified by iCON',
                      style: text.caption.copyWith(color: colors.textSecondary),
                    ),
                  ),
                  if (section.action.type != 'none')
                    PrimaryButton(
                      label: cfg.viewAllLabel,
                      expand: false,
                      onPressed: () => onAction(section.action),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
