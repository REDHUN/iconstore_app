import 'package:flutter/material.dart';

import '../../theme/theme.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Four segments with labels: Brand, Model, Condition, Get paid.
///
/// The exchange flow is five screens long and a shopper part-way through it
/// needs to know how much is left — otherwise the fourth question feels like it
/// could be the fortieth. The current segment fills on enter rather than
/// appearing full, which is what makes the bar read as progress rather than as
/// a decoration.
///
/// The announcement is "Step 2 of 4, Model", not four separate bars.
/// ─────────────────────────────────────────────────────────────────────────────
class StepProgress extends StatelessWidget {
  final List<String> labels;

  /// Zero-based.
  final int currentIndex;

  const StepProgress({
    super.key,
    required this.labels,
    required this.currentIndex,
  });

  /// The four steps of the sell and exchange flow, named as the design names
  /// them. Kept here so five screens cannot drift into four spellings.
  static const sell = ['Brand', 'Model', 'Condition', 'Get paid'];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final current = currentIndex.clamp(0, labels.length - 1);

    return Semantics(
      label: 'Step ${current + 1} of ${labels.length}, ${labels[current]}',
      container: true,
      child: ExcludeSemantics(
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: i == labels.length - 1 ? 0 : AppSpacing.s4 + 2,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Done and current are both black; only the current one
                      // animates into place, so the eye lands on where you are
                      // rather than on everywhere you have been.
                      _Segment(done: i < current, current: i == current),
                      const SizedBox(height: AppSpacing.s8),
                      Text(
                        labels[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.caption.copyWith(
                          color: i <= current
                              ? colors.textPrimary
                              : colors.textTertiary,
                          fontWeight: i == current
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final bool done;
  final bool current;

  const _Segment({required this.done, required this.current});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const height = 4.0;

    final track = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: AppRadius.chipR,
      ),
      child: const SizedBox(height: height, width: double.infinity),
    );

    if (!done && !current) return track;

    return Stack(
      children: [
        track,
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, constraints) => TweenAnimationBuilder<double>(
              // A completed segment is already full; only the current one
              // travels, and only on the frame the step arrives.
              tween: Tween(begin: done ? 1 : 0, end: 1),
              duration: AppMotion.of(context, AppMotion.enter),
              curve: AppMotion.curve,
              builder: (context, t, _) => Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  height: height,
                  width: constraints.maxWidth * t,
                  decoration: BoxDecoration(
                    color: colors.actionPrimary,
                    borderRadius: AppRadius.chipR,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
