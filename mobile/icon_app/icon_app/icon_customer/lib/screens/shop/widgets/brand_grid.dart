import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart' show NetImage;
import '../../../common/widgets/design/icon_primitives.dart';
import '../../../core/colors/app_colors.dart';
import '../../../core/design.dart';
import '../models/home_layout_model.dart';

/// Multi-column Shop-by-Brand grid with logos, names, and pure white tile surfaces.
class BrandGridSection extends StatelessWidget {
  final HomeSectionModel section;
  final ValueChanged<NavActionModel> onAction;

  const BrandGridSection({
    super.key,
    required this.section,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final items = section.items;
    if (items.isEmpty) return const SizedBox.shrink();

    final d = IconDesign.of(context);
    final cfg = section.config;
    final screenW = MediaQuery.sizeOf(context).width;
    final cols = screenW >= 640 ? 6 : cfg.columns.clamp(2, 4);
    final count = items.length.clamp(0, cfg.limit);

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
          child: GridView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: count,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: IconSpace.sm + 2,
              crossAxisSpacing: IconSpace.sm + 2,
              childAspectRatio: 0.95,
            ),
            itemBuilder: (_, i) {
              final item = items[i];
              final name = '${item['title'] ?? item['name'] ?? ''}'.trim();
              final logo = (item['image_url'] ?? item['logo']) as String?;
              final hasLogo = logo != null && logo.isNotEmpty;
              final action = item['action'] is Map
                  ? NavActionModel.fromJson(item['action'])
                  : NavActionModel(
                      type: 'brand',
                      targetId: (item['brand_id'] ?? item['id']) as int?,
                      title: name,
                    );

              return IconPressable(
                onTap: () => onAction(action),
                child: Container(
                  padding: const EdgeInsets.all(IconSpace.sm),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(IconRadius.lg),
                    border: Border.all(color: d.border),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Center(
                          child: hasLogo
                              ? NetImage(logo, height: 34)
                              : Text(
                                  name.isNotEmpty
                                      ? name.substring(0, 1).toUpperCase()
                                      : '?',
                                  style: IconType.section.copyWith(
                                    color: d.primary,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: IconType.badge.copyWith(
                          fontSize: 11.5,
                          color: d.textPrimary,
                        ),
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
