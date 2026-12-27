import 'package:flutter/material.dart';

import '../../../core/product_condition.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../models/home_layout_model.dart';

/// Shop-by-Condition tiles: Brand New and iCON Renewed.
///
/// The server builds the tiles from `phone_type` — one per store condition,
/// narrowed to the Store tab's own scope — and each already carries the
/// `condition` action that opens that condition's phones. Nothing here is
/// filtered out on an empty catalog: a shopper reads the row as the set of
/// choices the store offers, and a gap in it reads as a bug rather than as
/// "none in stock".
///
/// Each tile is its glyph, its name and how many phones sit behind it — the
/// count being the one fact that helps a shopper choose — and only iCON
/// Renewed carries a fill, which is what marks the store's own programme
/// without adding a badge. The server's `subtitle` is not drawn: tiles side
/// by side on a phone have room for a label, not for a sentence each, and the
/// wording it carried ("Factory sealed", "Quality tested & certified")
/// repeats what the condition page itself says.
class ConditionGridSection extends StatelessWidget {
  final HomeSectionModel section;
  final ValueChanged<NavActionModel> onAction;

  /// Shown when the admin left the section's own title empty.
  static const defaultTitle = 'Shop by Condition';

  static const _gap = AppSpacing.s12;

  /// How much width one tile needs for its own words before the row has to
  /// break.
  ///
  /// The binding constraint is the longest single word of a title — "Renewed"
  /// — on one of the title's two lines, with enough air left that it does not
  /// sit against the tile's edge. The glyph now has a line of its own above
  /// the title rather than sharing it, so the title has the tile's full width
  /// and needs less of it than it used to.
  ///
  /// Multiplied by the text scale below, so a row of three or more tiles
  /// breaks to two columns on a narrow phone, or once someone has asked for
  /// larger type. Two tiles always sit side by side.
  static const _minTileContentWidth = 72.0;

  /// The tile's own horizontal padding, both sides.
  static const _tilePadding = AppSpacing.s12 * 2;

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

    // How many tiles fit across before their titles start being cut.
    //
    // Two across is the floor and, with Brand New and iCON Renewed the only
    // store conditions, also what the row normally is. Were a third tile ever
    // sent, a third of a 320dp row — or of any row at a large text setting —
    // would not be enough for "iCON Renewed", and the section whose whole job
    // is naming the conditions would clip the name of the store's own
    // programme; below the threshold it breaks to two columns, in the order
    // the server sent, with the odd tile spanning the full width.
    final available =
        MediaQuery.sizeOf(context).width - cfg.paddingHorizontal * 2;
    final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
    final needed = _minTileContentWidth * scale + _tilePadding;
    final columns = _columnsFor(
      itemCount: items.length,
      available: available,
      needed: needed,
    );

    // The admin's `aspect_ratio` is deliberately not applied here. A tile is
    // a glyph, a name and a count — a label, not a picture — so a ratio
    // computed from the tile's width just padded the bottom of every tile
    // with dead space. Every other setting the section carries is honoured;
    // this one has nothing left to size.

    final rows = <List<int>>[];
    for (var i = 0; i < items.length; i += columns) {
      rows.add([for (var j = i; j < i + columns && j < items.length; j++) j]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cfg.showHeader) ...[
          SectionHeader(
            title: title,
            subtitle: section.subtitle,
            actionLabel: cfg.viewAllLabel,
            onAction: cfg.showViewAll && section.action.type != 'none'
                ? () => onAction(section.action)
                : null,
          ),
          const SizedBox(height: AppSpacing.heading),
        ],
        Padding(
          padding: EdgeInsets.symmetric(horizontal: cfg.paddingHorizontal),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var r = 0; r < rows.length; r++) ...[
                if (r > 0) const SizedBox(height: _gap),
                // IntrinsicHeight, not CrossAxisAlignment.stretch on its own:
                // the row sits inside a scroll view, so stretching alone asks
                // each tile for an infinite height. This way the tallest tile
                // in the row sets the height and its neighbours match it. At
                // two or three children the extra layout pass is cheap.
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var c = 0; c < rows[r].length; c++) ...[
                        if (c > 0) const SizedBox(width: _gap),
                        Expanded(
                          child: _ConditionTile(
                            item: items[rows[r][c]],
                            onAction: onAction,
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

/// The widest layout whose tiles still have room for their titles.
///
/// Never more columns than there are tiles, and never fewer than two: a single
/// column of full-width tiles is a list, not a row of choices, and reads as a
/// different section.
int _columnsFor({
  required int itemCount,
  required double available,
  required double needed,
}) {
  for (var columns = itemCount; columns > 2; columns--) {
    final width =
        (available - ConditionGridSection._gap * (columns - 1)) / columns;
    if (width >= needed) return columns;
  }
  return itemCount < 2 ? itemCount : 2;
}

class _ConditionTile extends StatelessWidget {
  final Map<String, dynamic> item;
  final ValueChanged<NavActionModel> onAction;

  static const _titleSize = 13.0;
  static const _titleHeight = 1.15;

  const _ConditionTile({required this.item, required this.onAction});

  static int _count(Object? v) =>
      v is num ? v.toInt() : (int.tryParse('${v ?? ''}') ?? 0);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final title = '${item['title'] ?? ''}'.trim();
    final phoneType = '${item['phone_type'] ?? ''}'.trim();
    final count = _count(item['count']);

    // Which condition a tile *is* comes from ProductCondition, the same rule
    // the product cards use, so a tile and the chips on the phones behind it
    // can never disagree.
    final condition = ProductCondition.fromText(phoneType, fallback: title);
    final renewed = condition == ProductCondition.renewed;

    // Nothing behind it to sell yet. The tile still shows — a shopper reads
    // the row as the set of choices the store offers, and a gap in it reads as
    // a bug rather than as "none in stock" — but it is dashed and says so.
    final comingSoon = count == 0;

    final action = item['action'] is Map
        ? NavActionModel.fromJson(item['action'])
        : NavActionModel(type: 'condition', phoneType: phoneType, title: title);

    // Every tile reserves the same two lines for its name, whatever its own
    // name comes to. Without this a one-line title ("Brand New") sat a line
    // lower than a two-line one ("iCON Renewed") and the footers never lined
    // up.
    final titleBlock =
        MediaQuery.textScalerOf(context).scale(_titleSize) * _titleHeight * 2;

    return AppCard(
      onTap: comingSoon ? null : () => onAction(action),
      semanticLabel: [
        title,
        if (comingSoon) 'coming soon' else '$count phones',
      ].join(', '),
      dashed: comingSoon,
      // The store's own programme is the one tile with a fill behind it: it is
      // where the margin is, and the tint is what says so without a badge.
      color: renewed ? colors.surfaceSelected : null,
      padding: const EdgeInsets.all(AppSpacing.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            condition.glyph,
            size: AppSize.iconLg,
            color: comingSoon
                ? colors.textDisabled
                : renewed
                ? colors.accent
                : colors.textPrimary,
          ),
          const SizedBox(height: AppSpacing.s12),
          SizedBox(
            height: titleBlock,
            child: Text(
              title,
              // Two lines: "iCON Renewed" wraps rather than ellipsising.
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: text.bodyStrong.copyWith(
                height: _titleHeight,
                color: comingSoon ? colors.textDisabled : colors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            comingSoon
                ? 'Coming soon'
                : '$count ${count == 1 ? 'phone' : 'phones'}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.caption.copyWith(
              color: comingSoon
                  ? colors.textDisabled
                  : renewed
                  ? colors.accent
                  : colors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}
