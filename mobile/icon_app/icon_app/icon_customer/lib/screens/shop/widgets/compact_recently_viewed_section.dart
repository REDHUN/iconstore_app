import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart' show NetImage;
import '../../../common/widgets/design/icon_primitives.dart';
import '../../../core/design.dart';
import '../../../core/format.dart';
import '../models/home_layout_model.dart';

/// Compact horizontal cards for Recently Viewed products.
///
/// Intentionally lightweight (thumbnail + name + current price) and hides
/// gracefully when the customer has no browsing history.
class CompactRecentlyViewedSection extends StatelessWidget {
  final HomeSectionModel section;
  final List<Map<String, dynamic>> recentlyViewed;
  final void Function(Map<String, dynamic> product, String heroScope)
  onProductTap;

  const CompactRecentlyViewedSection({
    super.key,
    required this.section,
    required this.recentlyViewed,
    required this.onProductTap,
  });

  static num _num(Object? v) => v is num ? v : (num.tryParse('$v') ?? 0);

  @override
  Widget build(BuildContext context) {
    if (recentlyViewed.isEmpty) return const SizedBox.shrink();

    final d = IconDesign.of(context);
    final cfg = section.config;
    final count = recentlyViewed.length.clamp(0, cfg.limit);
    final scope = 'recent-${section.id}';
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final railHeight = 76.0 + (textScale - 1.0).clamp(0.0, 1.0) * 24.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cfg.showHeader && (section.title ?? '').isNotEmpty) ...[
          IconSectionHeader(section.title!, trailing: section.subtitle),
          const SizedBox(height: IconSpace.heading),
        ],
        SizedBox(
          height: railHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: cfg.paddingHorizontal),
            itemCount: count,
            separatorBuilder: (_, _) => const SizedBox(width: IconSpace.sm + 2),
            itemBuilder: (_, i) {
              final p = recentlyViewed[i];
              final pid = p['id'];
              final name = '${p['name'] ?? ''}'.trim();
              final price = _num(p['price']);
              final img = p['image'] as String?;

              return SizedBox(
                width: 196,
                child: IconPressable(
                  onTap: () => onProductTap(p, scope),
                  child: Container(
                    padding: const EdgeInsets.all(IconSpace.sm),
                    decoration: BoxDecoration(
                      color: d.card,
                      borderRadius: BorderRadius.circular(IconRadius.lg),
                      border: Border.all(color: d.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: d.imageBackground,
                            borderRadius: BorderRadius.circular(IconRadius.sm),
                          ),
                          child: pid is int
                              ? Hero(
                                  tag: 'product-image-$scope-$pid',
                                  child: NetImage(img, height: 44),
                                )
                              : NetImage(img, height: 44),
                        ),
                        const SizedBox(width: IconSpace.sm + 2),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: IconType.product.copyWith(
                                  fontSize: 13,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                inr(price),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: IconType.price.copyWith(fontSize: 14.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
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
