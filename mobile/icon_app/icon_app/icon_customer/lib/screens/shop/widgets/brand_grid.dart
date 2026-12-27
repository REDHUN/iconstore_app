import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart' show NetImage;
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../models/home_layout_model.dart';
import 'brand_rail.dart';
import 'home_heading.dart';

/// Shop by brand: a row of logo tiles that scrolls sideways.
///
/// A rail rather than a grid. The catalogue carries more brands than fit a
/// phone's width, and a 4x2 grid of them was both the tallest block on the
/// home page and a promise that those eight were all there was.
///
/// A layout that asks for `rail` gets [BrandRail], which drops the names.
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
  static const _tile = AppHome.brand;

  static String _nameOf(Map<String, dynamic> item) =>
      '${item['title'] ?? item['name'] ?? ''}'.trim();

  static String? _logoOf(Map<String, dynamic> item) =>
      (item['image_url'] ?? item['logo']) as String?;

  static NavActionModel _actionOf(Map<String, dynamic> item) =>
      item['action'] is Map
      ? NavActionModel.fromJson(item['action'])
      : NavActionModel(
          type: 'brand',
          targetId: (item['brand_id'] ?? item['id']) as int?,
          title: _nameOf(item),
        );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final items = section.items;
    if (items.isEmpty) return const SizedBox.shrink();

    final cfg = section.config;
    final count = items.length.clamp(0, cfg.limit);
    if (cfg.displayStyle == 'rail') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HomeHeading(section: section, onAction: onAction),
          BrandRail(
            brands: [
              for (final item in items.take(count))
                (
                  name: _nameOf(item),
                  logo: _logoOf(item),
                  onTap: () => onAction(_actionOf(item)),
                ),
            ],
          ),
        ],
      );
    }

    // Rounded up: a line of type is laid out on whole pixels, and at large
    // sizes the part of one that was missing here drew an overflow stripe.
    final labelLine =
        (MediaQuery.textScalerOf(context).scale(text.caption.fontSize!) *
                (text.caption.height ?? 1.2))
            .ceilToDouble();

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
              final name = _nameOf(item);
              final logo = _logoOf(item);
              final hasLogo = logo != null && logo.isNotEmpty;

              return AppPressable(
                onTap: () => onAction(_actionOf(item)),
                semanticLabel: name,
                child: SizedBox(
                  width: _tile,
                  child: Column(
                    children: [
                      Container(
                        width: _tile,
                        height: _tile,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: colors.surface,
                          shape: BoxShape.circle,
                        ),
                        foregroundDecoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colors.borderHairline,
                            width: AppSize.hairline,
                          ),
                        ),
                        child: Center(
                          child: hasLogo
                              ? NetImage(logo, height: AppHome.brandLogo)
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
