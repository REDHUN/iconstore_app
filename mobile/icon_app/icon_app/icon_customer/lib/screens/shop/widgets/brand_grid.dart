import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart' show NetImage;
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../models/home_layout_model.dart';

/// Shop by brand: a row of logo tiles that scrolls sideways.
///
/// A rail rather than a grid. The catalogue carries more brands than fit a
/// phone's width, and a 4x2 grid of them was both the tallest block on the
/// home page and a promise that those eight were all there was.
class BrandGridSection extends StatelessWidget {
  final HomeSectionModel section;
  final ValueChanged<NavActionModel> onAction;

  const BrandGridSection({
    super.key,
    required this.section,
    required this.onAction,
  });

  /// The tile's side. Every logo is drawn into the same box, whatever its own
  /// proportions: left to themselves a tall wordmark and a square glyph gave
  /// the row two weights of brand and looked like a rendering fault.
  static const _tile = 64.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final items = section.items;
    if (items.isEmpty) return const SizedBox.shrink();

    final cfg = section.config;
    final count = items.length.clamp(0, cfg.limit);
    final labelLine =
        MediaQuery.textScalerOf(context).scale(text.caption.fontSize!) *
        (text.caption.height ?? 1.2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cfg.showHeader && (section.title ?? '').isNotEmpty) ...[
          SectionHeader(
            title: section.title!,
            subtitle: section.subtitle,
            actionLabel: cfg.viewAllLabel,
            onAction: cfg.showViewAll && section.action.type != 'none'
                ? () => onAction(section.action)
                : null,
          ),
          const SizedBox(height: AppSpacing.heading),
        ],
        SizedBox(
          height: _tile + AppSpacing.s8 + labelLine,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: AppSpacing.pageH,
            itemCount: count,
            clipBehavior: Clip.none,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.s12),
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

              return AppPressable(
                onTap: () => onAction(action),
                semanticLabel: name,
                child: SizedBox(
                  width: _tile,
                  child: Column(
                    children: [
                      Container(
                        width: _tile,
                        height: _tile,
                        padding: const EdgeInsets.all(AppSpacing.s12),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colors.borderHairline,
                            width: AppSize.hairline,
                          ),
                        ),
                        child: Center(
                          child: hasLogo
                              ? NetImage(logo, height: AppSize.iconLg)
                              : Text(
                                  name.isNotEmpty
                                      ? name.substring(0, 1).toUpperCase()
                                      : '?',
                                  style: text.bodyStrong,
                                ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: text.caption.copyWith(
                          color: colors.textSecondary,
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
