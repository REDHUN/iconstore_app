import 'package:flutter/material.dart';

import '../../../common/widgets/design/icon_merchandising.dart';
import '../../../core/colors/legacy_colors.dart';
import '../../../core/design.dart';
import '../models/home_layout_model.dart';

/// Compact announcement banner strip configurable from Odoo.
class AnnouncementStripSection extends StatelessWidget {
  final HomeSectionModel section;
  final ValueChanged<NavActionModel> onAction;

  const AnnouncementStripSection({
    super.key,
    required this.section,
    required this.onAction,
  });

  static const _icons = <String, IconData>{
    'verified_user': Icons.verified_user_outlined,
    'local_offer': Icons.local_offer_outlined,
    'bolt': Icons.bolt_rounded,
    'local_shipping': Icons.local_shipping_outlined,
    'autorenew': Icons.autorenew_rounded,
    'campaign': Icons.campaign_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final first = section.items.isNotEmpty ? section.items.first : null;
    final text = section.title ?? '${first?['title'] ?? ''}'.trim();
    if (text.isEmpty) return const SizedBox.shrink();

    final d = IconDesign.of(context);
    final bg = iconHexColor(
      first?['bg_color'] ?? section.config.bgColor,
      LegacyColors.primarySoft,
    );
    final fg = iconHexColor(
      first?['text_color'] ?? section.config.textColor,
      d.primary,
    );
    final iconKey = '${first?['icon_name'] ?? section.config.icon ?? ''}';
    final iconData = _icons[iconKey] ?? Icons.verified_user_outlined;

    final action = first != null && first['action'] is Map
        ? NavActionModel.fromJson(first['action'])
        : section.action;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: section.config.paddingHorizontal,
      ),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(IconRadius.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: action.type == 'none' ? null : () => onAction(action),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: IconSpace.md,
              vertical: IconSpace.sm + 1,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(IconRadius.md),
              border: Border.all(color: d.border.withValues(alpha: 0.7)),
            ),
            child: Row(
              children: [
                Icon(iconData, size: 17, color: fg),
                const SizedBox(width: IconSpace.sm),
                Expanded(
                  child: Text(
                    text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: IconType.badge.copyWith(
                      fontSize: 12,
                      height: 1.25,
                      color: fg,
                    ),
                  ),
                ),
                if (action.type != 'none') ...[
                  const SizedBox(width: IconSpace.xs),
                  Icon(Icons.chevron_right_rounded, size: 17, color: fg),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
