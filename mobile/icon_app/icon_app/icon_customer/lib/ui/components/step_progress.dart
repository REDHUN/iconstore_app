import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'fit_labels.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Four lines with labels: Brand, Model, Condition, Get paid.
///
/// The exchange flow is five screens long and a shopper part-way through it
/// needs to know how much is left — otherwise the fourth question feels like it
/// could be the fortieth. A finished step is drawn in the ink of the text, the
/// current one in the accent, and one still to come faintly. The current line
/// fills on enter rather than appearing full, which is what makes the bar read
/// as progress rather than as a decoration.
///
/// It takes its colours from the ground it is on: white and orange on the navy
/// header, dark on a white page.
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

  static const _gap = AppSpacing.s4 + 2;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final current = currentIndex.clamp(0, labels.length - 1);
    final style = context.text.caption;
    // Measured in the weight of the current label, the widest of the two.
    final bold = style.copyWith(fontWeight: FontWeight.w600);

    return Semantics(
      label: 'Step ${current + 1} of ${labels.length}, ${labels[current]}',
      container: true,
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, box) {
            final scaler = fitLabels(
              context,
              labels: labels,
              style: bold,
              room: (box.maxWidth - _gap * (labels.length - 1)) / labels.length,
            );
            return Row(
              children: [
                for (final (i, label) in labels.indexed) ...[
                  if (i > 0) const SizedBox(width: _gap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _Line(done: i < current, current: i == current),
                        const SizedBox(height: AppSpacing.s8),
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textScaler: scaler,
                          style: (i == current ? bold : style).copyWith(
                            color: i <= current
                                ? colors.textPrimary
                                : colors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  final bool done;
  final bool current;

  const _Line({required this.done, required this.current});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    Widget line(Color color) => DecoratedBox(
      decoration: BoxDecoration(color: color, borderRadius: AppRadius.chipR),
      child: const SizedBox(height: AppExchange.step, width: double.infinity),
    );

    if (done) return line(colors.textPrimary);
    final rest = line(
      colors.textPrimary.withValues(alpha: AppExchange.stepRest),
    );
    if (!current) return rest;

    return Stack(
      children: [
        rest,
        Positioned.fill(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: AppMotion.of(context, AppMotion.enter),
            curve: AppMotion.curve,
            builder: (context, t, child) => FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: t,
              child: child,
            ),
            child: line(colors.accent),
          ),
        ),
      ],
    );
  }
}
