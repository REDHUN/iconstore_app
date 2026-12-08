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
    final cols = screenW >= 640 ? 6 : cfg.columns.clamp(2, 4);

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
              childAspectRatio: cfg.aspectRatio.clamp(0.9, 2.2),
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
                    borderRadius: BorderRadius.circular(IconRadius.lg),
                    border: Border.all(color: d.border),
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
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: IconType.label.copyWith(
                              fontSize: 13,
                              height: 1.2,
                              color: fg,
                            ),
                          ),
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
                                      color: fg.withValues(alpha: 0.72),
                                    ),
                                  ),
                                )
                              else
                                const Spacer(),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 13,
                                color: d.primary,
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
