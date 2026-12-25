import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../models/home_layout_model.dart';
import 'category_tiles.dart';
import 'home_heading.dart';

/// More from iCON: a large card for the first thing the server lists, and a
/// small tile for each of the others.
///
/// The order is the server's, and the order says which one is large. It is not
/// written here that the large one sells phones.
class ServiceLinksSection extends StatelessWidget {
  final HomeSectionModel section;
  final ValueChanged<NavActionModel> onAction;

  const ServiceLinksSection({
    super.key,
    required this.section,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      for (final item in section.items)
        if (HomeTile.of(item).title.isNotEmpty) item,
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    final rest = items.skip(1).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeHeading(section: section, onAction: onAction),
        Padding(
          padding: AppSpacing.pageH,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ServiceCard(item: items.first, onAction: onAction),
              for (var i = 0; i < rest.length; i += 2) ...[
                const SizedBox(height: AppSpacing.grid),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _ServiceTile(item: rest[i], onAction: onAction),
                      ),
                      if (i + 1 < rest.length) ...[
                        const SizedBox(width: AppSpacing.grid),
                        Expanded(
                          child: _ServiceTile(
                            item: rest[i + 1],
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

/// The large card: words and a button on navy, and a phone standing in a warm
/// light on the right with its foot below the edge.
class _ServiceCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final ValueChanged<NavActionModel> onAction;

  const _ServiceCard({required this.item, required this.onAction});

  @override
  Widget build(BuildContext context) {
    final tile = HomeTile.of(item);
    final ground = AppHome.ground(
      context.colors,
      from: item['bg_color'],
      to: item['bg_color_end'],
    );
    final label = '${item['cta_label'] ?? ''}'.trim();
    final opens = tile.action.type != 'none';
    final button = opens && label.isNotEmpty && label != 'false';
    final pictured = (tile.image ?? '').isNotEmpty;

    return InverseColors(
      ground: ground.colors.first,
      child: LayoutBuilder(
        builder: (context, box) {
          final text = context.text;
          final phone =
              AppHome.servicePhone * box.maxWidth / AppHome.serviceWidth;
          final card = ClipRRect(
            borderRadius: AppRadius.panelR,
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: ground),
              child: SoftGlow(
                light: pictured ? GlowLight.warmDark : null,
                child: Stack(
                  children: [
                    if (pictured)
                      Positioned(
                        top: AppHome.servicePhoneTop,
                        right: AppSpacing.s8,
                        bottom: 0,
                        width: phone,
                        child: TilePicture(
                          tile.image,
                          fit: BoxFit.fitWidth,
                          alignment: Alignment.topCenter,
                        ),
                      ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppHome.service,
                        minWidth: double.infinity,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.s20),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: EdgeInsets.only(
                                right: pictured ? phone : 0,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(tile.title, style: text.sectionSmall),
                                  if (tile.subtitle.isNotEmpty) ...[
                                    const SizedBox(height: AppSpacing.s4),
                                    ConstrainedBox(
                                      constraints: BoxConstraints(
                                        maxWidth: MediaQuery.textScalerOf(
                                          context,
                                        ).scale(AppHome.serviceWords),
                                      ),
                                      child: Text(
                                        tile.subtitle,
                                        style: text.bodySmall,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (button) ...[
                              const SizedBox(height: AppSpacing.s12),
                              PillButton(
                                label: label,
                                onTap: () => onAction(tile.action),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
          // With no button of its own the whole card is the way in.
          return opens && !button
              ? AppPressableCard(
                  onTap: () => onAction(tile.action),
                  semanticLabel: tile.spoken,
                  child: card,
                )
              : card;
        },
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  final Map<String, dynamic> item;
  final ValueChanged<NavActionModel> onAction;

  const _ServiceTile({required this.item, required this.onAction});

  static AppGlyph _glyph(String name) => switch (name) {
    'build' || 'repair' || 'handyman' || 'construction' => AppGlyph.repair,
    'local_offer' || 'sell' || 'tag' => AppGlyph.tag,
    'store' || 'storefront' => AppGlyph.store,
    'currency_rupee' || 'payments' => AppGlyph.rupee,
    'local_shipping' || 'delivery' => AppGlyph.truck,
    'verified_user' || 'warranty' => AppGlyph.shield,
    _ => AppGlyph.phone,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final tile = HomeTile.of(item);
    return HomeTilePress(
      tile: tile,
      onAction: onAction,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppHome.serviceTile),
        padding: const EdgeInsets.all(AppSpacing.s16),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.panelR,
          border: Border.all(color: colors.border, width: AppSize.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcon(_glyph('${item['icon_name'] ?? ''}')),
            const SizedBox(height: AppSpacing.s16),
            Text(tile.title, style: text.cardTitle),
            if (tile.subtitle.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s4),
              Text(
                tile.subtitle,
                style: text.caption.copyWith(color: colors.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
