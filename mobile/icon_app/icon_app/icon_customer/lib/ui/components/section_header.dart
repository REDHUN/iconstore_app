import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_buttons.dart';
import 'app_chips.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// A section heading, optionally with an eyebrow above, a line of supporting
/// text below, and a "View all" to the right.
///
/// Every shelf on the home page starts with one of these, so the page has one
/// vertical rhythm instead of each section inventing its own heading.
/// ─────────────────────────────────────────────────────────────────────────────
class SectionHeader extends StatelessWidget {
  final String title;

  /// A small bronze uppercase label above the title.
  final String? eyebrow;

  /// One line under the title. Kept short: this is a subtitle, not a paragraph.
  final String? subtitle;

  /// The right-hand action. Usually "View all"; null leaves the row to the
  /// title alone.
  final String? actionLabel;
  final VoidCallback? onAction;

  final EdgeInsetsGeometry padding;

  const SectionHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.actionLabel = 'View all',
    this.onAction,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.page),
  });

  @override
  Widget build(BuildContext context) {
    final text = context.text;

    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (eyebrow != null) ...[
                  Eyebrow(eyebrow!),
                  const SizedBox(height: AppSpacing.s4 + 2),
                ],
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.section,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          if (onAction != null && actionLabel != null) ...[
            const SizedBox(width: AppSpacing.s12),
            // Aligned to the title's own line rather than to the block, so a
            // section with a subtitle does not drag "View all" down with it.
            Padding(
              padding: EdgeInsets.only(
                top: eyebrow == null ? 0 : AppSpacing.s16,
              ),
              child: TextAction(
                label: actionLabel!,
                trailingIcon: Icons.arrow_forward_rounded,
                onPressed: onAction,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
