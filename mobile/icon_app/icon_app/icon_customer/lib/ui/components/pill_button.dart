import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_glyph.dart';
import 'app_pressable.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The white pill on a navy block: "Shop now", "See all checks".
///
/// Painted 44 high and tapped at 48. Inside [InverseColors] it is white with
/// navy words; on the page itself it is navy with white ones.
/// ─────────────────────────────────────────────────────────────────────────────
class PillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const PillButton({super.key, required this.label, required this.onTap});

  static const _tapMargin = (AppSize.minTap - AppMasthead.heroButton) / 2;

  /// The room it takes, tap area included.
  static double heightOf(BuildContext context) =>
      AppMasthead.heroButton * AppMasthead.scaleOf(context) + _tapMargin * 2;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppPressable(
      onTap: onTap,
      semanticLabel: label,
      enforceMinTap: false,
      child: Container(
        height: AppMasthead.heroButton * AppMasthead.scaleOf(context),
        margin: const EdgeInsets.symmetric(vertical: _tapMargin),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20),
        decoration: BoxDecoration(
          color: colors.actionPrimary,
          borderRadius: AppRadius.chipR,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.label.copyWith(
                  color: colors.onActionPrimary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            AppIcon(
              AppGlyph.arrowRight,
              size: AppSize.iconTab,
              color: colors.onActionPrimary,
            ),
          ],
        ),
      ),
    );
  }
}
