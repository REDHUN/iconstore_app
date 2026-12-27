import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart' show NetImage;
import '../../../common/widgets/design/icon_merchandising.dart';
import '../../../common/widgets/design/icon_primitives.dart';
import '../../../core/design.dart';
import '../../../theme/theme.dart';
import '../models/home_layout_model.dart';

/// Wide promotional strip placed between product sections.
class PromotionalStripSection extends StatelessWidget {
  final HomeSectionModel section;
  final ValueChanged<NavActionModel> onAction;

  const PromotionalStripSection({
    super.key,
    required this.section,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final item = section.items.isNotEmpty ? section.items.first : null;
    final img = (item?['image_url'] ?? section.imageUrl) as String?;
    final title =
        '${item?['title'] ?? item?['headline'] ?? section.title ?? ''}'.trim();
    final subtitle = '${item?['subtitle'] ?? section.subtitle ?? ''}'.trim();

    if ((img == null || img.isEmpty) && title.isEmpty) {
      return const SizedBox.shrink();
    }

    final d = IconDesign.of(context);
    final cfg = section.config;
    final radius = BorderRadius.circular(cfg.borderRadius);
    final action = item != null && item['action'] is Map
        ? NavActionModel.fromJson(item['action'])
        : section.action;

    if (img != null && img.isNotEmpty) {
      final aspect = cfg.aspectRatio.clamp(3.0, 8.0);
      final width =
          MediaQuery.sizeOf(context).width - cfg.paddingHorizontal * 2;
      final height = (width / aspect).clamp(62.0, 120.0);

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

    final bg = iconHexColor(
      item?['bg_color'] ?? cfg.bgColor,
      context.colors.surfaceSelected,
    );
    final fg = iconHexColor(item?['text_color'] ?? cfg.textColor, d.primary);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: cfg.paddingHorizontal),
      child: IconPressable(
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: d.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: action.type == 'none' ? null : () => onAction(action),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: IconSpace.lg,
                vertical: IconSpace.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.iconType.title.copyWith(color: fg),
                        ),
                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.iconType.caption.copyWith(
                              color: fg.withValues(alpha: 0.78),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (action.type != 'none')
                    Icon(Icons.arrow_forward_rounded, size: 18, color: fg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
