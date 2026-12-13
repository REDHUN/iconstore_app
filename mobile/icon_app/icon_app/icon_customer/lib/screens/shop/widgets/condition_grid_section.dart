import 'package:flutter/material.dart';

import '../../../common/widgets/design/icon_merchandising.dart';
import '../../../common/widgets/design/icon_primitives.dart';
import '../../../core/design.dart';
import '../../../core/product_condition.dart';
import '../../../theme/app_tokens.dart';
import '../models/home_layout_model.dart';

/// Shop-by-Condition tiles: Brand New, iCON Renewed and Pre-Owned.
///
/// The server builds the tiles from `phone_type`, so there are always three
/// and each already carries the `condition` action that opens that condition's
/// phones. Nothing here is filtered out on an empty catalog: a shopper reads
/// the row as the set of choices the store offers, and a gap in it reads as a
/// bug rather than as "none in stock".
///
/// All three tiles are plain cards: the only colour is the pastel chip behind
/// each glyph, so no one condition is sold harder than the others. Each tile
/// is its glyph, its name and how many phones sit behind it — the count being
/// the one fact that helps a shopper choose. The server's `subtitle` is not
/// drawn: three tiles side by side on a phone have room for a label, not for
/// a sentence each, and the wording it carried ("Factory sealed", "Quality
/// tested & certified") repeats what the condition page itself says.
class ConditionGridSection extends StatelessWidget {
  final HomeSectionModel section;
  final ValueChanged<NavActionModel> onAction;

  /// Shown when the admin left the section's own title empty.
  static const defaultTitle = 'Shop by Condition';

  static const _gap = IconSpace.sm + 2;

  /// How much width one tile needs for its own words before the row has to
  /// break.
  ///
  /// The binding constraint is the title, which shares its line with the
  /// glyph chip: the chip and its gap, plus room for the longest single word
  /// of a title ("Renewed") on one of its two lines.
  ///
  /// Multiplied by the text scale below, so the row stays three-up on an
  /// ordinary phone and breaks to two columns on a 320dp one, or once someone
  /// has asked for larger type.
  static const _minTileContentWidth = 78.0;

  /// The tile's own horizontal padding, both sides.
  static const _tilePadding = 11.0 * 2;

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
    // Three across is the design, and on a 390dp phone at normal text size
    // that is what it stays. On a 320dp phone, or at a large text setting, a
    // third of the row is not enough for "iCON Renewed" and the section whose
    // whole job is naming the three conditions was clipping the name of the
    // store's own programme. Below the threshold it breaks to two columns, in
    // the order the server sent, with the odd tile spanning the full width.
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
/// column of three full-width tiles is a list, not a row of choices, and reads
/// as a different section.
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

  /// The glyph chip, which now shares the title's line.
  static const _glyph = 24.0;

  static const _titleSize = 13.0;
  static const _titleHeight = 1.15;

  const _ConditionTile({required this.item, required this.onAction});

  /// The icon and accent for a condition.
  ///
  /// Which condition a tile *is* comes from [ProductCondition], the same rule
  /// the product cards use, so a tile and the chips on the phones behind it can
  /// never disagree. Matched on `phone_type` with the title as a fallback, so a
  /// renamed tile still gets its own look.
  ({IconData icon, Color accent}) _visual(
    String phoneType,
    String title,
    IconDesign d,
  ) {
    final condition = ProductCondition.fromText(phoneType, fallback: title);
    return (
      icon: condition.glyph,
      accent: switch (condition) {
        // The store's own programme carries the brand green.
        ProductCondition.renewed => d.primary,
        // The chip foregrounds, so a tile's footer and the chip on the phones
        // behind it are the same colour rather than two different greens.
        ProductCondition.brandNew => AppTokens.chipNewText,
        ProductCondition.preOwned => AppTokens.chipUsedText,
      },
    );
  }

  static int _count(Object? v) =>
      v is num ? v.toInt() : (int.tryParse('${v ?? ''}') ?? 0);

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final title = '${item['title'] ?? ''}'.trim();
    final phoneType = '${item['phone_type'] ?? ''}'.trim();
    final count = _count(item['count']);
    final visual = _visual(phoneType, title, d);

    // The pastel the server sends tints the icon chip rather than the whole
    // tile: a full pastel wash behind dark text reads as washed out, while a
    // plain card with one coloured chip keeps the three tiles telling apart.
    final chip = iconHexColor(item['bg_color'], d.fill);

    final action = item['action'] is Map
        ? NavActionModel.fromJson(item['action'])
        : NavActionModel(type: 'condition', phoneType: phoneType, title: title);

    // Every tile reserves the same two lines for its name, whatever its own
    // name comes to. Without this the one-line titles ("Brand New",
    // "Pre-Owned") sat a line lower than the two-line one ("iCON Renewed")
    // and the three footers never lined up.
    final titleBlock =
        MediaQuery.textScalerOf(context).scale(_titleSize) * _titleHeight * 2;

    return IconPressable(
      onTap: () => onAction(action),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: d.card,
          borderRadius: BorderRadius.circular(IconRadius.xl),
          border: Border.all(color: d.border),
        ),
        padding: const EdgeInsets.all(11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Glyph and name on one line. The glyph used to sit on a row of
            // its own above the name, which cost every tile a line of height
            // and read as two separate things rather than as one label.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: _glyph,
                  height: _glyph,
                  decoration: BoxDecoration(
                    color: chip,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(visual.icon, size: 15, color: visual.accent),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: SizedBox(
                    height: titleBlock,
                    child: Text(
                      title,
                      // Two lines: "iCON Renewed" wraps rather than
                      // ellipsising.
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: IconType.title.copyWith(
                        fontSize: _titleSize,
                        fontWeight: FontWeight.w700,
                        height: _titleHeight,
                        color: d.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: IconSpace.sm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    count > 0
                        ? '$count ${count == 1 ? 'phone' : 'phones'}'
                        : 'Coming soon',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: IconType.badge.copyWith(
                      fontWeight: FontWeight.w700,
                      color: visual.accent,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 13,
                  color: visual.accent,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
