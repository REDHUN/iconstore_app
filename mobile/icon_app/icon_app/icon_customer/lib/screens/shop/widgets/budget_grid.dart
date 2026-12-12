import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart' show NetImage;
import '../../../common/widgets/design/icon_merchandising.dart';
import '../../../common/widgets/design/icon_primitives.dart';
import '../../../core/colors/app_colors.dart';
import '../../../core/design.dart';
import '../models/home_layout_model.dart';

/// Configurable Shop-by-Budget grid (Under ₹10k, ₹15k, ₹20k, ₹30k, ₹50k, Above ₹50k).
class BudgetGridSection extends StatelessWidget {
  final HomeSectionModel section;
  final ValueChanged<NavActionModel> onAction;

  const BudgetGridSection({
    super.key,
    required this.section,
    required this.onAction,
  });

  static const _pastels = [
    AppColors.primarySoft,
    AppColors.accentSoft,
    AppColors.pastelPeach,
    AppColors.pastelBlue,
    AppColors.pastelLilac,
    AppColors.fill,
  ];

  @override
  Widget build(BuildContext context) {
    final items = section.items;
    if (items.isEmpty) return const SizedBox.shrink();

    final d = IconDesign.of(context);
    final cfg = section.config;
    final screenW = MediaQuery.sizeOf(context).width;
    final cols = screenW >= 640
        ? 6
        : (screenW < 340 ? 2 : cfg.columns.clamp(2, 4));
    // A tile is sized by ratio, so scaled-up text would otherwise have to fit
    // a box drawn for the default size: the tiles get taller instead.
    final textScale = MediaQuery.textScalerOf(context).scale(13.5) / 13.5;
    final aspect =
        cfg.aspectRatio.clamp(0.9, 2.2) /
        (1 + (textScale - 1).clamp(0.0, 1.0) * 0.6);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cfg.showHeader && (section.title ?? '').isNotEmpty) ...[
          IconSectionHeader(
            section.title!,
            trailing: section.subtitle,
            actionLabel: cfg.showViewAll ? cfg.viewAllLabel : null,
            onAction: cfg.showViewAll ? () => onAction(section.action) : null,
          ),
          const SizedBox(height: IconSpace.heading),
        ],
        Padding(
          padding: EdgeInsets.symmetric(horizontal: cfg.paddingHorizontal),
          child: GridView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: IconSpace.sm + 2,
              crossAxisSpacing: IconSpace.sm + 2,
              childAspectRatio: aspect,
            ),
            itemBuilder: (_, i) {
              final item = items[i];
              final bg = iconHexColor(
                item['bg_color'],
                _pastels[i % _pastels.length],
              );
              final fg = iconHexColor(item['text_color'], d.textPrimary);
              final img = item['image_url'] as String?;
              final title = '${item['title'] ?? ''}'.trim();
              final subtitle = '${item['subtitle'] ?? ''}'.trim();
              final action = item['action'] is Map
                  ? NavActionModel.fromJson(item['action'])
                  : NavActionModel(
                      type: 'price_range',
                      minPrice: (item['min_price'] as num?)?.toDouble(),
                      maxPrice: (item['max_price'] as num?)?.toDouble(),
                      title: title,
                    );

              return IconPressable(
                onTap: () => onAction(action),
                child: Container(
                  padding: const EdgeInsets.all(IconSpace.sm + 2),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(IconRadius.md),
                  ),
                  child: Stack(
                    children: [
                      if (img != null && img.isNotEmpty)
                        Positioned(
                          right: -4,
                          bottom: -4,
                          width: 44,
                          height: 44,
                          child: Opacity(
                            opacity: 0.85,
                            child: NetImage(img, height: 44),
                          ),
                        ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.topLeft,
                              child: Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: IconType.label.copyWith(
                                  fontSize: 13.5,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                  color: fg,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: IconSpace.xs),
                          Row(
                            children: [
                              if (subtitle.isNotEmpty)
                                Expanded(
                                  child: Text(
                                    subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: IconType.caption.copyWith(
                                      fontSize: 10.5,
                                      color: fg.withValues(alpha: 0.66),
                                    ),
                                  ),
                                )
                              else
                                const Spacer(),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 13,
                                color: fg.withValues(alpha: 0.7),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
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
