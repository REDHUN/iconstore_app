import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../models/home_layout_model.dart';

/// The heading of a section in the new home design: the title, and on the same
/// line a "View all" with an arrow.
///
/// The row is as tall as the link's tap area, which is taller than the words.
/// [slackOf] is the difference above them, and whoever spaces the sections
/// takes it off, so the gap on the screen is the gap in the drawing.
class HomeHeading extends StatelessWidget {
  final HomeSectionModel section;
  final ValueChanged<NavActionModel> onAction;

  const HomeHeading({super.key, required this.section, required this.onAction});

  static bool shownFor(HomeSectionModel section) =>
      section.config.showHeader && (section.title ?? '').isNotEmpty;

  static double slackOf(BuildContext context) {
    final style = context.text.section;
    final line =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
    return math.max(0, (AppSize.minTap - line) / 2);
  }

  @override
  Widget build(BuildContext context) {
    if (!shownFor(section)) return const SizedBox.shrink();
    final text = context.text;
    final title = section.title!;
    final subtitle = section.subtitle ?? '';
    final link = section.config.viewAllLabel;
    final linked = section.config.showViewAll && section.action.type != 'none';

    return Padding(
      padding: AppSpacing.pageH,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.minTap),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.section,
                    ),
                  ),
                ),
                if (linked)
                  AppPressable(
                    onTap: () => onAction(section.action),
                    // Every section says "View all"; read out of its place it
                    // has to say all of what.
                    semanticLabel: '$link, $title',
                    child: Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.s12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(link, maxLines: 1, style: text.label),
                          const SizedBox(width: AppSpacing.s8),
                          const AppIcon(
                            AppGlyph.arrowRight,
                            size: AppSize.iconTab,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (subtitle.isNotEmpty) Text(subtitle, style: text.bodySmall),
          SizedBox(
            height: subtitle.isNotEmpty
                ? AppHome.heading
                : math.max(0, AppHome.heading - slackOf(context)),
          ),
        ],
      ),
    );
  }
}
