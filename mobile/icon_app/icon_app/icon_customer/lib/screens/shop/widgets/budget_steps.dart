import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../../ui/components/fit_labels.dart';

/// One price range on the stairs: "Under" over "₹10k".
typedef BudgetStep = ({
  String words,
  String amount,
  Object? ground,
  Object? ink,
  VoidCallback onTap,
});

/// Shop by Budget in the new home design: steps that rise with the price, from
/// pale to navy.
///
/// The steps share the width equally. When the type is too large for that they
/// keep the size of their words and scroll sideways: an amount is never cut
/// short, and never shrunk below what the shopper asked for.
class BudgetSteps extends StatelessWidget {
  final List<BudgetStep> steps;

  const BudgetSteps({super.key, required this.steps});

  /// Too few to climb, or too many to read, is a row of chips instead.
  static bool fits(int count) => count >= 2 && count <= AppHome.maxSteps;

  static const _padding = AppSpacing.s12;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final scaler = MediaQuery.textScalerOf(context);
    var words = 0.0;
    for (final step in steps) {
      words = math.max(
        words,
        math.max(
          labelWidth(context, step.words, text.caption, scaler),
          labelWidth(context, step.amount, text.price, scaler),
        ),
      );
    }

    double line(TextStyle s) => s.fontSize! * s.height!;
    final grown =
        scaler.scale(text.caption.fontSize!) * text.caption.height! +
        scaler.scale(text.price.fontSize!) * text.price.height! -
        line(text.caption) -
        line(text.price);
    final rise =
        (AppHome.stepLast - AppHome.stepFirst) / math.max(1, steps.length - 1);

    return LayoutBuilder(
      builder: (context, box) {
        final gaps = AppSpacing.s8 * (steps.length - 1);
        final room = box.maxWidth - AppSpacing.page * 2;
        final width = math.max(
          (room - gaps) / steps.length,
          words.ceilToDouble() + _padding * 2,
        );
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: AppSpacing.pageH,
          clipBehavior: Clip.none,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.s8),
                SizedBox(
                  width: width,
                  height: AppHome.stepFirst + rise * i + grown,
                  child: _Step(
                    step: steps[i],
                    place: i / math.max(1, steps.length - 1),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Step extends StatelessWidget {
  final BudgetStep step;

  /// 0 for the first, 1 for the last.
  final double place;

  const _Step({required this.step, required this.place});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final ground = AppPalette.fromHex(
      step.ground,
      Color.lerp(colors.surfaceSelected, colors.actionPrimary, place)!,
    );
    final ink = AppPalette.fromHex(
      step.ink,
      AppHome.isDark(ground) ? colors.textOnInverse : colors.textPrimary,
    );
    return AppPressable(
      onTap: step.onTap,
      semanticLabel: '${step.words} ${step.amount}'.trim(),
      child: Container(
        alignment: Alignment.bottomLeft,
        padding: const EdgeInsets.fromLTRB(
          BudgetSteps._padding,
          0,
          0,
          AppSpacing.s16,
        ),
        decoration: BoxDecoration(color: ground, borderRadius: AppRadius.cardR),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (step.words.isNotEmpty)
              Text(
                step.words,
                maxLines: 1,
                softWrap: false,
                style: text.caption.copyWith(color: AppHome.quiet(ink)),
              ),
            Text(
              step.amount,
              maxLines: 1,
              softWrap: false,
              style: text.price.copyWith(color: ink),
            ),
          ],
        ),
      ),
    );
  }
}
