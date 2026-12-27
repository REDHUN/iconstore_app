import 'package:flutter/material.dart';

import '../../theme/theme.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// All / iPhone / Android, with an indicator that slides under the chosen one.
///
/// Unlike [SegmentedSwitcher] this has no track and no fill: it is a row of
/// words with a rule beneath, for a tab that filters a list rather than
/// switching what the screen is. The two are not interchangeable — a switcher
/// changes the page, a tab bar changes the rows on it.
/// ─────────────────────────────────────────────────────────────────────────────
class AppTabBar extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  /// Spreads the tabs across the full width instead of packing them left.
  final bool stretch;

  const AppTabBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.stretch = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final selected = selectedIndex.clamp(0, labels.length - 1);

    return SizedBox(
      height: AppSize.control,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth / labels.length;
          return Stack(
            children: [
              // The hairline the indicator runs along, full width, so the row
              // reads as one control rather than as separate underlined words.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: ColoredBox(
                  color: colors.borderHairline,
                  child: const SizedBox(
                    height: AppSize.hairline,
                    width: double.infinity,
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < labels.length; i++)
                    stretch
                        ? Expanded(child: _tab(context, i, selected))
                        : _tab(context, i, selected),
                ],
              ),
              if (stretch)
                AnimatedPositioned(
                  duration: AppMotion.of(context, AppMotion.standard),
                  curve: AppMotion.curve,
                  left: width * selected,
                  width: width,
                  bottom: 0,
                  child: Center(
                    child: Container(
                      height: 2,
                      width: width * 0.5,
                      decoration: BoxDecoration(
                        color: colors.actionPrimary,
                        borderRadius: AppRadius.chipR,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _tab(BuildContext context, int index, int selected) {
    final colors = context.colors;
    final isSelected = index == selected;
    return Semantics(
      button: true,
      selected: isSelected,
      label: labels[index],
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(index),
          child: Container(
            constraints: const BoxConstraints(minWidth: AppSize.minTap),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                AnimatedDefaultTextStyle(
                  duration: AppMotion.of(context, AppMotion.standard),
                  curve: AppMotion.curve,
                  style: context.text.buttonSmall.copyWith(
                    color: isSelected
                        ? colors.textPrimary
                        : colors.textTertiary,
                  ),
                  child: Text(labels[index]),
                ),
                const SizedBox(height: AppSpacing.s8),
                // The indicator for the packed layout travels with its own tab
                // rather than being positioned over the row, because the tabs
                // are not equal widths there and there is nothing to measure.
                if (!stretch)
                  AnimatedContainer(
                    duration: AppMotion.of(context, AppMotion.standard),
                    curve: AppMotion.curve,
                    height: 2,
                    width: isSelected ? 20 : 0,
                    decoration: BoxDecoration(
                      color: colors.actionPrimary,
                      borderRadius: AppRadius.chipR,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
