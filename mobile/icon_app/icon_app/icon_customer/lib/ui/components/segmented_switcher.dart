import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'fit_labels.dart';

/// One choice in a [SegmentedSwitcher].
class SegmentItem {
  final String label;
  final IconData? icon;

  /// Shown at the right-hand end of the segment, for a variant row that
  /// carries a price: "256 GB  +₹1,800".
  final String? trailing;

  /// A segment that cannot be chosen — a storage size or a grade that is out
  /// of stock. It stays in the row, struck through, because a shopper needs to
  /// know the option exists and is gone.
  final bool unavailable;

  const SegmentItem({
    required this.label,
    this.icon,
    this.trailing,
    this.unavailable = false,
  });
}

/// ─────────────────────────────────────────────────────────────────────────────
/// A white track with a black pill that slides to whatever was tapped.
///
/// The app's one answer to "pick one of these": Store / Marketplace / Repair at
/// the top of the home page, Condition and Storage on a product page, and the
/// Yes / No on every question in the exchange flow. One control in three places
/// rather than three controls, so the gesture means the same thing everywhere.
///
/// The pill slides rather than cutting, which is the only way the eye follows
/// *which* segment was chosen rather than just noticing that one is now black.
/// Under reduced motion it jumps, and the final state is identical.
/// ─────────────────────────────────────────────────────────────────────────────
class SegmentedSwitcher extends StatelessWidget {
  final List<SegmentItem> items;

  /// The chosen segment, or a negative number for none.
  ///
  /// "None" is a real state in the exchange questionnaire: a question nobody
  /// has answered must not look as though Yes were already selected, or an
  /// unanswered form reads as a filled-in one.
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  /// What the group as a whole is choosing, for the screen reader:
  /// "Condition", "Service".
  final String? semanticGroupLabel;

  /// Equal-width segments. Off for a row whose labels differ a lot in length,
  /// where equal columns would strand a short one in a wide box.
  final bool equalWidths;

  final double height;

  /// Paints the chosen segment's glyph in [AppColors.accent] rather than in
  /// the pill's own ink.
  ///
  /// For the service switcher only: the pill there is a white block on a navy
  /// masthead, and an all-navy glyph-plus-label made the chosen service read
  /// as a disabled button. One orange mark says "you are here" without adding
  /// a second fill to a header that already has three.
  final bool accentSelectedIcon;

  const SegmentedSwitcher({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onChanged,
    this.semanticGroupLabel,
    this.equalWidths = true,
    this.height = AppSize.control,
    this.accentSelectedIcon = false,
  });

  /// Clear on each side of a label, inside its segment.
  static const _labelPad = AppSpacing.s4 + 2;

  /// Whether every one of [labels] has room for its full size in a switcher
  /// [width] wide with equal segments.
  ///
  /// A label that does not is shrunk to its segment, and a long one ends up too
  /// small to read. Ask first, and offer such answers as a list instead.
  static bool fits(
    BuildContext context, {
    required List<String> labels,
    required double width,
  }) {
    final room = (width - AppSize.hairline * 2) / labels.length - _labelPad * 2;
    final scaler = MediaQuery.textScalerOf(context);
    return labels.every(
      (label) =>
          labelWidth(context, label, context.text.buttonSmall, scaler) <= room,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    assert(items.isNotEmpty, 'A switcher with no segments has nothing to say.');
    final answered = selectedIndex >= 0;
    final selected = answered ? selectedIndex.clamp(0, items.length - 1) : -1;

    return Semantics(
      label: semanticGroupLabel,
      container: true,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: colors.surfaceMuted,
          borderRadius: AppRadius.chipR,
          border: Border.all(color: colors.border, width: AppSize.hairline),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final count = items.length;
            final segmentWidth = constraints.maxWidth / count;

            return Stack(
              children: [
                // The pill. One widget that moves, rather than a fill that
                // appears on the chosen segment and vanishes from the last one.
                if (answered)
                  AnimatedPositioned(
                    duration: AppMotion.of(context, AppMotion.standard),
                    curve: AppMotion.curve,
                    left: segmentWidth * selected,
                    top: 0,
                    bottom: 0,
                    width: segmentWidth,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.s4 - 1),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.actionPrimary,
                          borderRadius: AppRadius.chipR,
                        ),
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < count; i++)
                        equalWidths
                            ? Expanded(child: _segment(context, i, selected))
                            : _segment(context, i, selected),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _segment(BuildContext context, int index, int selected) {
    final colors = context.colors;
    final item = items[index];
    final isSelected = index == selected;
    final enabled = !item.unavailable;

    final fg = !enabled
        ? colors.textDisabled
        : isSelected
        ? colors.onActionPrimary
        : colors.textSecondary;

    final iconColor = enabled && isSelected && accentSelectedIcon
        ? colors.accent
        : fg;

    return Semantics(
      button: true,
      selected: isSelected,
      enabled: enabled,
      label: [
        item.label,
        if (item.trailing != null) item.trailing,
        if (item.unavailable) 'sold out',
      ].join(', '),
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? () => onChanged(index) : null,
          child: AnimatedDefaultTextStyle(
            duration: AppMotion.of(context, AppMotion.standard),
            curve: AppMotion.curve,
            style: context.text.buttonSmall.copyWith(color: fg),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: _labelPad),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (item.icon != null) ...[
                      Icon(item.icon, size: AppSize.iconSm, color: iconColor),
                      const SizedBox(width: AppSpacing.s4),
                    ],
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: item.unavailable
                              ? TextStyle(
                                  decoration: TextDecoration.lineThrough,
                                  decorationColor: fg,
                                )
                              : null,
                        ),
                      ),
                    ),
                    if (item.trailing != null) ...[
                      const SizedBox(width: AppSpacing.s4),
                      Text(item.trailing!, maxLines: 1),
                    ],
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
