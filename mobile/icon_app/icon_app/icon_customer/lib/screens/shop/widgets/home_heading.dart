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

  /// Off where the design has no line under the title.
  final bool showSubtitle;

  /// Between the words and what they head.
  final double gap;

  const HomeHeading({
    super.key,
    required this.section,
    required this.onAction,
    this.showSubtitle = true,
    this.gap = AppHome.heading,
  });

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
    final subtitle = showSubtitle ? section.subtitle ?? '' : '';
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
                  HeadingLink(
                    label: link,
                    title: title,
                    onTap: () => onAction(section.action),
                  ),
              ],
            ),
          ),
          if (subtitle.isNotEmpty) Text(subtitle, style: text.bodySmall),
          SizedBox(
            height: subtitle.isNotEmpty
                ? gap
                : math.max(0, gap - slackOf(context)),
          ),
        ],
      ),
    );
  }
}

/// The "View all" and its arrow at the end of a heading's line.
class HeadingLink extends StatelessWidget {
  final String label;

  /// What it is all of.
  final String title;
  final VoidCallback onTap;

  const HeadingLink({
    super.key,
    required this.label,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      onTap: onTap,
      // Every section says "View all"; read out of its place it has to say all
      // of what.
      semanticLabel: '$label, $title',
      child: Padding(
        padding: const EdgeInsets.only(left: AppSpacing.s12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, maxLines: 1, style: context.text.label),
            const SizedBox(width: AppSpacing.s8),
            const AppIcon(AppGlyph.arrowRight, size: AppSize.iconTab),
          ],
        ),
      ),
    );
  }
}
