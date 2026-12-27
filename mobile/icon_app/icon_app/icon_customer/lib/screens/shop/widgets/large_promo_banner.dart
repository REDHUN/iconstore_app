import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart' show NetImage;
import '../../../common/widgets/design/icon_merchandising.dart';
import '../../../common/widgets/design/icon_primitives.dart';
import '../../../core/design.dart';
import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../models/home_layout_model.dart';

/// Large promotional banner supporting both full-bleed uploaded artwork and
/// structured Flutter banner cards with starting price, gradient, and CTA.
class LargePromoBannerSection extends StatelessWidget {
  final HomeSectionModel section;
  final ValueChanged<NavActionModel> onAction;

  const LargePromoBannerSection({
    super.key,
    required this.section,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final item = section.items.isNotEmpty ? section.items.first : null;
    final img =
        (item?['image_url'] ?? item?['image'] ?? section.imageUrl) as String?;
    final title =
        '${item?['title'] ?? item?['headline'] ?? section.title ?? ''}'.trim();
    final subtitle = '${item?['subtitle'] ?? section.subtitle ?? ''}'.trim();
    final badge =
        '${item?['badge_text'] ?? item?['badge'] ?? section.config.badgeText ?? ''}'
            .trim();
    final cta = '${item?['cta_label'] ?? section.config.ctaLabel ?? 'Shop now'}'
        .trim();
    final startingPrice = item?['starting_price'] as num?;
    final priceText =
        '${item?['price_text'] ?? section.config.priceText ?? (startingPrice != null && startingPrice > 0 ? 'Starting ${inr(startingPrice)}' : '')}'
            .trim();

    if ((img == null || img.isEmpty) && title.isEmpty) {
      return const SizedBox.shrink();
    }

    final d = IconDesign.of(context);
    final cfg = section.config;
    final radius = BorderRadius.circular(
      cfg.borderRadius < IconRadius.xxl ? IconRadius.hero : cfg.borderRadius,
    );
    final action = item != null && item['action'] is Map
        ? NavActionModel.fromJson(item['action'])
        : section.action;

    final width = MediaQuery.sizeOf(context).width - cfg.paddingHorizontal * 2;
    final height = (width / cfg.aspectRatio.clamp(1.4, 3.5)).clamp(
      150.0,
      236.0,
    );

    // Pure uploaded artwork when there is no structured headline
    final isArtworkOnly =
        (item?['type'] == 'image') ||
        (img != null && img.isNotEmpty && title.isEmpty);
    if (isArtworkOnly && img != null) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: cfg.paddingHorizontal),
        child: IconPressable(
          child: Material(
            color: d.imageBackground,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: action.type == 'none' ? null : () => onAction(action),
              child: SizedBox(
                height: height,
                width: double.infinity,
                child: NetImage(
                  img,
                  height: height,
                  fit: BoxFit.cover,
                  bleed: true,
                ),
              ),
            ),
          ),
        ),
      );
    }

    final start = iconHexColor(item?['bg_color'] ?? cfg.bgColor, d.primary);
    final end = iconHexColor(item?['bg_color_end'] ?? cfg.bgColorEnd, start);
    // As on the hero carousel, the panel's colour comes from the campaign, so
    // the copy and the button pick their own contrast against it.
    final onLight = start.computeLuminance() > 0.55;
    final fg = iconHexColor(
      item?['text_color'] ?? cfg.textColor,
      onLight ? context.colors.textPrimary : context.colors.surface,
    );
    final ctaBg = onLight
        ? context.colors.actionPrimary
        : context.colors.accent;
    final ctaFg = onLight
        ? context.colors.onActionPrimary
        : context.colors.onAccent;
    final priceColor = onLight
        ? context.colors.actionPrimary
        : context.colors.accent;
    final hasImage = img != null && img.isNotEmpty;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: cfg.paddingHorizontal),
      child: IconPressable(
        child: Material(
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
              color: start == end ? start : null,
              gradient: start == end
                  ? null
                  : LinearGradient(
                      colors: [start, end],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
            ),
            child: InkWell(
              onTap: action.type == 'none' ? null : () => onAction(action),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: hasImage ? 140 : 0),
                child: Stack(
                  children: [
                    if (hasImage)
                      Positioned(
                        right: 8,
                        top: 10,
                        bottom: 10,
                        width: 126,
                        child: LayoutBuilder(
                          builder: (_, c) => NetImage(img, height: c.maxHeight),
                        ),
                      ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        IconSpace.lg,
                        IconSpace.lg,
                        hasImage ? 140 : IconSpace.lg,
                        IconSpace.lg,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (badge.isNotEmpty) ...[
                            IconBadge.accent(badge),
                            const SizedBox(height: IconSpace.xs + 2),
                          ],
                          if (title.isNotEmpty)
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.iconType.page.copyWith(
                                color: fg,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.6,
                                height: 1.14,
                              ),
                            ),
                          if (subtitle.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.iconType.caption.copyWith(
                                color: fg.withValues(alpha: 0.85),
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                          const SizedBox(height: IconSpace.md + 2),
                          Row(
                            children: [
                              if (priceText.isNotEmpty) ...[
                                Text(
                                  priceText,
                                  style: context.iconType.title.copyWith(
                                    color: priceColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: IconSpace.md),
                              ],
                              Container(
                                padding: const EdgeInsets.fromLTRB(
                                  18,
                                  11,
                                  15,
                                  11,
                                ),
                                decoration: BoxDecoration(
                                  color: ctaBg,
                                  borderRadius: BorderRadius.circular(
                                    IconRadius.pill,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      cta.isEmpty ? 'Shop now' : cta,
                                      style: IconType.button.copyWith(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                        color: ctaFg,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 15,
                                      color: ctaFg,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
