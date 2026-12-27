import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/drawing.dart';
import '../../../ui/components/fit_labels.dart';
import '../../repair_landing/widgets/repair_step_page.dart';
import '../../shell/widgets/sky_sheet_page.dart';

/// "Sell your phone" on the sky, with the step it is at, and the boy with his
/// phone behind the search that stands under it. The words keep their room: he
/// gets smaller, or goes.
class SellTop extends StatelessWidget {
  final String title;
  final String label;
  final SkyInk ink;

  /// Whether there is a page to go back to.
  final bool back;

  const SellTop({
    super.key,
    required this.title,
    required this.label,
    required this.ink,
    required this.back,
  });

  /// Not larger than the names of the other pages may get.
  static Widget _clamped(Widget child) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: AppMasthead.maxTextScale,
    child: child,
  );

  static TextScaler _scaler(BuildContext context) => MediaQuery.textScalerOf(
    context,
  ).clamp(maxScaleFactor: AppMasthead.maxTextScale);

  /// How high it is, down to the search.
  double heightOf(BuildContext context) {
    final text = context.text;
    final scaler = _scaler(context);
    final words = AppMarket.line(AppSell.title(text, ink.words), scaler) * 2;
    final step = AppMarket.line(AppRepair.stepWords(text, ink.words), scaler);
    return ((back
                ? AppSell.backTop + AppSize.minTap + AppSell.backFoot
                : AppSell.titleTop) +
            words +
            AppSell.stepTop +
            step +
            AppRepair.barsTop +
            AppRepair.bars +
            AppSell.topFoot)
        .ceilToDouble();
  }

  /// The narrowest room in which the title stands on two lines.
  double _twoLines(BuildContext context) {
    final style = AppSell.title(context.text, ink.words);
    final scaler = _scaler(context);
    final words = title.split(' ');
    var least = labelWidth(context, title, style, scaler);
    for (var i = 1; i < words.length; i++) {
      double width(Iterable<String> part) =>
          labelWidth(context, part.join(' '), style, scaler);
      least = math.min(
        least,
        math.max(width(words.take(i)), width(words.skip(i))),
      );
    }
    return least.ceilToDouble() + 1;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final two = _twoLines(context);
      final step = StepWords.widthOf(
        context,
        step: 1,
        steps: AppSell.steps,
        label: label,
      );
      final words = [two, step, AppSell.barsWidth].reduce(math.max);
      final boy = AppSell.boyScale(box.maxWidth - words);
      return SizedBox(
        height: heightOf(context),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (boy > 0)
              Positioned.fill(
                child: ExcludeSemantics(
                  child: ClipRect(
                    clipper: const _FootOnly(),
                    child: _Boy(scale: boy),
                  ),
                ),
              ),
            _clamped(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (back) ...[
                    const SizedBox(height: AppSell.backTop),
                    Transform.translate(
                      offset: const Offset(-AppAccount.backOut, 0),
                      child: Semantics(container: true, child: const SkyBack()),
                    ),
                    const SizedBox(height: AppSell.backFoot),
                  ] else
                    const SizedBox(height: AppSell.titleTop),
                  SizedBox(
                    width: math.min(two, box.maxWidth),
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        maxLines: 2,
                        style: AppSell.title(context.text, ink.words),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSell.stepTop),
                  // Each is read by itself, and not as a part of the title.
                  Semantics(
                    container: true,
                    child: StepWords(
                      step: 1,
                      steps: AppSell.steps,
                      label: label,
                      ink: ink,
                    ),
                  ),
                  const SizedBox(height: AppRepair.barsTop),
                  SizedBox(
                    width: AppSell.barsWidth,
                    child: StepBars(step: 1, steps: AppSell.steps, ink: ink),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// The boy in front of a round light, as much of him as is seen over the search.
class _Boy extends StatelessWidget {
  final double scale;

  const _Boy({required this.scale});

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        right: AppSell.lightRight * scale,
        bottom: (AppSell.lightSeen - AppSell.light) * scale,
        width: AppSell.light * scale,
        height: AppSell.light * scale,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: AppRepair.light(context.colors),
            shape: BoxShape.circle,
          ),
        ),
      ),
      Positioned(
        right: AppSell.boyRight * scale,
        bottom: (AppSell.boySeen - AppSell.boySize.height) * scale,
        width: AppSell.boySize.width * scale,
        height: AppSell.boySize.height * scale,
        child: Drawing(AppSell.boy, height: AppSell.boySize.height * scale),
      ),
    ],
  );
}

/// Cuts at the foot and nowhere else.
class _FootOnly extends CustomClipper<Rect> {
  const _FootOnly();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-size.width, -size.height, size.width * 2, size.height);

  @override
  bool shouldReclip(_FootOnly old) => false;
}
