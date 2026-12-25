import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../../ui/components/fit_labels.dart';
import 'budget_phone.dart';

/// One price range on the stairs: "Under" over "₹10k".
typedef BudgetStep = ({
  String words,
  String amount,
  Object? ground,
  Object? ink,
  VoidCallback onTap,
});

/// Shop by Budget in the new home design: one pale panel with its own heading,
/// and in it steps that rise with the price, from pale to navy, with a phone
/// standing on each.
///
/// The steps share the width equally. When the type is too large for that they
/// keep the size of their words and scroll sideways: an amount is never cut
/// short, and never shrunk below what the shopper asked for.
class BudgetSteps extends StatelessWidget {
  final List<BudgetStep> steps;

  /// Null leaves the heading out.
  final String? title;
  final String? subtitle;

  /// A [HeadingLink], when the section leads somewhere as a whole.
  final Widget? link;

  const BudgetSteps({
    super.key,
    required this.steps,
    this.title,
    this.subtitle,
    this.link,
  });

  /// Too few to climb, or too many to read, is a row of chips instead.
  static bool fits(int count) => count >= 2 && count <= AppHome.maxSteps;

  static const _inset = AppSpacing.s16;

  /// Between the words and the side of their step, at the least.
  static const _side = AppSpacing.s4;

  @override
  Widget build(BuildContext context) => Padding(
    padding: AppSpacing.pageH,
    child: ClipRRect(
      borderRadius: AppRadius.heroCardR,
      child: ColoredBox(
        color: AppHome.stairs(context.colors),
        child: LayoutBuilder(
          builder: (context, box) => _build(context, box.maxWidth),
        ),
      ),
    ),
  );

  Widget _build(BuildContext context, double panel) {
    final text = context.text;
    final scaler = MediaQuery.textScalerOf(context);
    double line(TextStyle s) => scaler.scale(s.fontSize!) * s.height!;
    double wide(String words, TextStyle style) =>
        labelWidth(context, words, style, scaler).ceilToDouble();

    final amount = AppHome.stepAmount(text);
    var words = 0.0;
    for (final step in steps) {
      words = math.max(
        words,
        math.max(wide(step.words, text.caption), wide(step.amount, amount)),
      );
    }
    final share = panel / steps.length;
    final column = math.max(share, words + _side * 2);
    final scrolls = column > share;

    // How far the words have grown beyond the drawing.
    final grown =
        line(text.caption) +
        line(amount) -
        text.caption.fontSize! * text.caption.height! -
        amount.fontSize! * amount.height!;
    final last = math.max(1, steps.length - 1);
    double height(int i) =>
        AppHome.stepFirst +
        (AppHome.stepLast - AppHome.stepFirst) * i / last +
        grown;

    // The heading stands over the first steps, where there is room above the
    // phones. The panel grows only when a phone would run into it.
    final title = this.title ?? '';
    final subtitle = this.subtitle ?? '';
    var headingRight = 0.0;
    var headingBottom = 0.0;
    if (title.isNotEmpty) {
      final room = panel - _inset * 2;
      final widest = math.max(
        wide(title, text.section),
        wide(subtitle, text.bodySmall),
      );
      final whole = link != null || widest > room;
      headingRight = whole ? panel : _inset + widest;
      headingBottom =
          AppHome.stairsTop +
          math.max(
            link == null ? 0 : AppSize.minTap,
            linesOf(context, title, text.section, width: room, max: 2) *
                    line(text.section) +
                linesOf(
                      context,
                      subtitle,
                      text.bodySmall,
                      width: room,
                      max: 2,
                    ) *
                    line(text.bodySmall),
          );
    }
    var tall = 0.0;
    for (var i = 0; i < steps.length; i++) {
      final under = scrolls || column * i < headingRight + AppSpacing.s8;
      final above = under && title.isNotEmpty
          ? math.max(AppHome.stairsPhoneTop, headingBottom + AppSpacing.s12)
          : AppHome.stairsPhoneTop;
      tall = math.max(tall, above + AppHome.stepPhone.height + height(i));
    }

    return SizedBox(
      height: tall,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: scrolls ? null : const NeverScrollableScrollPhysics(),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < steps.length; i++)
                    SizedBox(
                      width: column,
                      child: _Step(
                        step: steps[i],
                        amount: amount,
                        height: height(i),
                        place: i / last,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (title.isNotEmpty)
            Positioned(
              left: _inset,
              right: _inset,
              top: AppHome.stairsTop,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.section,
                          ),
                        ),
                        if (subtitle.isNotEmpty)
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodySmall,
                          ),
                      ],
                    ),
                  ),
                  ?link,
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final BudgetStep step;
  final TextStyle amount;
  final double height;

  /// 0 for the first, 1 for the last.
  final double place;

  const _Step({
    required this.step,
    required this.amount,
    required this.height,
    required this.place,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ground = AppPalette.fromHex(
      step.ground,
      Color.lerp(colors.borderHairline, colors.headerGround, place)!,
    );
    final ink = AppPalette.fromHex(
      step.ink,
      AppHome.isDark(ground) ? colors.textOnInverse : colors.textPrimary,
    );
    const phones = AppPalette.budgetPhones;
    final phone = phones[(place * (phones.length - 1)).round()];
    // The phone is part of the target: it is what a finger goes for.
    return AppPressable(
      onTap: step.onTap,
      semanticLabel: '${step.words} ${step.amount}'.trim(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BudgetPhone(
            colors: phone.colors,
            cameras: phone.cameras,
            island: phone.island,
          ),
          Container(
            width: double.infinity,
            height: height,
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: AppSpacing.s12),
            color: ground,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (step.words.isNotEmpty)
                  Text(
                    step.words,
                    maxLines: 1,
                    softWrap: false,
                    style: context.text.caption.copyWith(
                      color: AppHome.quiet(ink),
                    ),
                  ),
                Text(
                  step.amount,
                  maxLines: 1,
                  softWrap: false,
                  style: amount.copyWith(color: ink),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
