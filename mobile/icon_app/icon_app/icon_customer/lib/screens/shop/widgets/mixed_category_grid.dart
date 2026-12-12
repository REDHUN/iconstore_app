import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart' show NetImage;
import '../../../common/widgets/design/icon_merchandising.dart';
import '../../../common/widgets/design/icon_primitives.dart';
import '../../../core/colors/app_colors.dart';
import '../../../core/design.dart';
import '../models/home_layout_model.dart';

/// Cashify-inspired mixed category grid supporting configurable row arrangements
/// (e.g., 2 large pastel tiles in row 1 followed by 3 smaller tiles in row 2).
class MixedCategoryGridSection extends StatelessWidget {
  final HomeSectionModel section;
  final ValueChanged<NavActionModel> onAction;

  const MixedCategoryGridSection({
    super.key,
    required this.section,
    required this.onAction,
  });

  static const _fallbackPastels = [
    AppColors.pastelLilac,
    AppColors.pastelBlue,
    AppColors.pastelMint,
    AppColors.pastelPeach,
    AppColors.accentSoft,
    AppColors.pastelSlate,
  ];

  List<List<Map<String, dynamic>>> _buildRows() {
    final items = section.items;
    if (items.isEmpty) return const [];

    // 1. Explicit rowPattern in section config (e.g. [2, 3])
    final pattern = section.config.rowPattern;
    if (pattern.isNotEmpty) {
      final rows = <List<Map<String, dynamic>>>[];
      var cursor = 0;
      for (final count in pattern) {
        if (cursor >= items.length) break;
        final end = (cursor + count).clamp(0, items.length);
        rows.add(items.sublist(cursor, end));
        cursor = end;
      }
      if (cursor < items.length) {
        final cols = section.config.columns.clamp(2, 4);
        while (cursor < items.length) {
          final end = (cursor + cols).clamp(0, items.length);
          rows.add(items.sublist(cursor, end));
          cursor = end;
        }
      }
      return rows;
    }

    // 2. Group by item's row_group if items declare distinct groups
    final hasExplicitGroups = items.any(
      (e) => (e['row_group'] as int?) != null,
    );
    if (hasExplicitGroups) {
      final map = <int, List<Map<String, dynamic>>>{};
      for (final item in items) {
        final g = (item['row_group'] as int?) ?? 1;
        map.putIfAbsent(g, () => []).add(item);
      }
      final keys = map.keys.toList()..sort();
      return [for (final k in keys) map[k]!];
    }

    // 3. Sensible default: 2 large tiles on row 1, 3 smaller tiles on row 2+
    if (items.length <= 2) return [items];
    final rows = <List<Map<String, dynamic>>>[items.sublist(0, 2)];
    var cursor = 2;
    while (cursor < items.length) {
      final end = (cursor + 3).clamp(0, items.length);
      rows.add(items.sublist(cursor, end));
      cursor = end;
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final rows = _buildRows();
    if (rows.isEmpty) return const SizedBox.shrink();

    final cfg = section.config;
    var colorIdx = 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cfg.showHeader && (section.title ?? '').isNotEmpty) ...[
          IconSectionHeader(
            section.title!,
            actionLabel: cfg.showViewAll ? cfg.viewAllLabel : null,
            onAction: cfg.showViewAll ? () => onAction(section.action) : null,
          ),
          const SizedBox(height: IconSpace.heading),
        ],
        Padding(
          padding: EdgeInsets.symmetric(horizontal: cfg.paddingHorizontal),
          child: Column(
            children: [
              for (var r = 0; r < rows.length; r++) ...[
                if (r > 0) const SizedBox(height: IconSpace.sm + 2),
                Row(
                  children: [
                    for (var c = 0; c < rows[r].length; c++) ...[
                      if (c > 0) const SizedBox(width: IconSpace.sm + 2),
                      Expanded(
                        flex: (rows[r][c]['col_span'] as int?) ?? 1,
                        child: _CategoryTile(
                          item: rows[r][c],
                          isLarge:
                              rows[r].length <= 2 ||
                              rows[r][c]['tile_size'] == 'large',
                          fallbackColor:
                              _fallbackPastels[(colorIdx++) %
                                  _fallbackPastels.length],
                          onTap: () => onAction(
                            NavActionModel.fromJson(rows[r][c]['action']),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final Map<String, dynamic> item;
  final bool isLarge;
  final Color fallbackColor;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.item,
    required this.isLarge,
    required this.fallbackColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final title = '${item['title'] ?? item['name'] ?? ''}'.trim();
    final subtitle = '${item['subtitle'] ?? ''}'.trim();
    final img = (item['image_url'] ?? item['image']) as String?;
    final hasImage = img != null && img.isNotEmpty;
    final bg = iconHexColor(item['bg_color'] ?? item['color'], fallbackColor);
    final fg = iconHexColor(item['text_color'], d.textPrimary);

    return IconPressable(
      onTap: onTap,
      child: Container(
        height: isLarge ? 118 : 112,
        padding: EdgeInsets.all(isLarge ? IconSpace.lg - 2 : IconSpace.sm),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(IconRadius.xxl),
        ),
        child: isLarge
            ? Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: IconType.title.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            letterSpacing: -0.3,
                            color: fg,
                          ),
                        ),
                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          // One line, whole words, never an ellipsis: the
                          // subtitle shrinks to fit the width the artwork
                          // leaves it. Fading it instead cut "Certified &
                          // tested" to "Certified & tes", which reads as a
                          // rendering fault rather than as short copy.
                          Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                subtitle,
                                maxLines: 1,
                                softWrap: false,
                                style: IconType.caption.copyWith(
                                  fontSize: 11.5,
                                  color: fg.withValues(alpha: 0.68),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: IconSpace.xs),
                  SizedBox(
                    width: 60,
                    height: 60,
                    child: hasImage
                        ? NetImage(img, height: 60)
                        : Icon(
                            Icons.smartphone_outlined,
                            size: 32,
                            color: d.primary,
                          ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: Center(
                      child: hasImage
                          ? NetImage(img, height: 52)
                          : Icon(
                              Icons.smartphone_outlined,
                              size: 28,
                              color: d.primary,
                            ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: IconType.badge.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
