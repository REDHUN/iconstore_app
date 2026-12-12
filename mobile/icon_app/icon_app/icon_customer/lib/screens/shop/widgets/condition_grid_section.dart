import 'package:flutter/material.dart';

import '../../../common/widgets/design/icon_merchandising.dart';
import '../../../common/widgets/design/icon_primitives.dart';
import '../../../core/design.dart';
import '../models/home_layout_model.dart';

/// Shop-by-Condition tiles: Brand New, iCON Renewed and Pre-Owned.
///
/// The server builds the tiles from `phone_type`, so there are always three
/// and each already carries the `condition` action that opens that condition's
/// phones. Nothing here is filtered out on an empty catalog: a shopper reads
/// the row as the set of choices the store offers, and a gap in it reads as a
/// bug rather than as "none in stock".
class ConditionGridSection extends StatelessWidget {
  final HomeSectionModel section;
  final ValueChanged<NavActionModel> onAction;

  /// Shown when the admin left the section's own title empty.
  static const defaultTitle = 'Shop by Condition';

  const ConditionGridSection({
    super.key,
    required this.section,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final items = section.items;
    if (items.isEmpty) return const SizedBox.shrink();

    final cfg = section.config;
    final title = (section.title ?? '').trim().isNotEmpty
        ? section.title!.trim()
        : defaultTitle;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cfg.showHeader) ...[
          IconSectionHeader(
            title,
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
          // Not CrossAxisAlignment.stretch: the row is laid out inside a
          // scroll view, so stretching asks each tile for an infinite height.
          // Equal widths and one aspect ratio already give the three tiles the
          // same height as each other.
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(width: IconSpace.sm + 2),
                Expanded(
                  child: _ConditionTile(
                    item: items[i],
                    aspectRatio: cfg.aspectRatio,
                    onAction: onAction,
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

class _ConditionTile extends StatelessWidget {
  final Map<String, dynamic> item;
  final double aspectRatio;
  final ValueChanged<NavActionModel> onAction;

  const _ConditionTile({
    required this.item,
    required this.aspectRatio,
    required this.onAction,
  });

  ({IconData icon, Color accent}) _visual(
    String phoneType,
    String title,
    IconDesign d,
  ) {
    final key = phoneType.isNotEmpty ? phoneType : title.toLowerCase();
    if (key.contains('new')) {
      return (icon: Icons.auto_awesome_rounded, accent: const Color(0xFF2563EB));
    }
    if (key.contains('refurb') || key.contains('renew')) {
      return (icon: Icons.verified_rounded, accent: d.primary);
    }
    return (icon: Icons.sell_rounded, accent: const Color(0xFFD97706));
  }

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final title = '${item['title'] ?? ''}'.trim();
    final subtitle = '${item['subtitle'] ?? ''}'.trim();
    final phoneType = '${item['phone_type'] ?? ''}'.trim();
    final bg = iconHexColor(item['bg_color'], d.fill);
    final visual = _visual(phoneType, title, d);
    final action = item['action'] is Map
        ? NavActionModel.fromJson(item['action'])
        : NavActionModel(
            type: 'condition',
            phoneType: phoneType,
            title: title,
          );

    return IconPressable(
      onTap: () => onAction(action),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [bg, Color.lerp(bg, Colors.white, 0.45)!],
            ),
            borderRadius: BorderRadius.circular(IconRadius.xl),
            border: Border.all(color: visual.accent.withValues(alpha: 0.16)),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -14,
                bottom: -14,
                child: IgnorePointer(
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: visual.accent.withValues(alpha: 0.08),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: visual.accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(
                            visual.icon,
                            size: 16,
                            color: visual.accent,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: visual.accent.withValues(alpha: 0.65),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: IconType.title.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                        color: d.textPrimary,
                      ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: IconType.badge.copyWith(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          height: 1.2,
                          color: d.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
