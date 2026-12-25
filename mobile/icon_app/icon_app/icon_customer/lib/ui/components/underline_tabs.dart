import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'fit_labels.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Brand New / iCON Renewed: two equal words with one orange line that slides
/// under whichever is chosen.
///
/// The line is as wide as the word it is under, not as wide as the column, and
/// changes length as it travels. That is the difference between this and
/// [AppTabBar], which filters a list: this one changes what the whole page is
/// selling.
///
/// Draw it on a dark block, inside [InverseColors].
/// ─────────────────────────────────────────────────────────────────────────────
class UnderlineTabs extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const UnderlineTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  static double heightOf(BuildContext context) =>
      AppMasthead.underlineTabHeight * AppMasthead.scaleOf(context);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final selected = selectedIndex.clamp(0, labels.length - 1);

    return SizedBox(
      height: heightOf(context),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: AppMasthead.maxTextScale,
        child: Builder(
          builder: (context) => DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: AppMasthead.rule(colors.textPrimary),
                  width: AppSize.hairline,
                ),
              ),
            ),
            child: Padding(
              padding: AppSpacing.pageH,
              child: LayoutBuilder(
                builder: (context, box) {
                  final column = box.maxWidth / labels.length;
                  final style = context.text.cardTitle;
                  final scaler = fitLabels(
                    context,
                    labels: labels,
                    style: style,
                    room: column - AppSpacing.s8 * 2,
                  );
                  final word = labelWidth(
                    context,
                    labels[selected],
                    style,
                    scaler,
                  );
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: Row(
                          children: [
                            for (var i = 0; i < labels.length; i++)
                              Expanded(
                                child: _tab(context, i, i == selected, scaler),
                              ),
                          ],
                        ),
                      ),
                      AnimatedPositioned(
                        duration: AppMotion.of(context, AppMotion.standard),
                        curve: AppMotion.curve,
                        left: column * selected + (column - word) / 2,
                        width: word,
                        bottom: 0,
                        height: AppMasthead.underline,
                        child: ColoredBox(color: colors.accent),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(BuildContext context, int index, bool chosen, TextScaler scaler) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: chosen,
      label: labels[index],
      onTap: () => onChanged(index),
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(index),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
            child: Center(
              child: AnimatedDefaultTextStyle(
                duration: AppMotion.of(context, AppMotion.standard),
                curve: AppMotion.curve,
                style: context.text.cardTitle.copyWith(
                  color: chosen ? colors.textPrimary : colors.textSecondary,
                ),
                child: Text(labels[index], maxLines: 1, textScaler: scaler),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
