import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/fit_labels.dart';
import '../../shell/widgets/sky_sheet_page.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// One of the pages after the Repair tab: a [SkySheetPage] with its step under
/// its name.
/// ─────────────────────────────────────────────────────────────────────────────
class RepairStepPage extends StatelessWidget {
  final String title;

  /// A line right under [title].
  final String? under;
  final int step;
  final int steps;

  /// What this step is about: "Your Device".
  final String label;
  final Widget child;

  /// The bar at the foot of the page.
  final Widget? bar;

  /// What the page is about, at the other end of the row with the step: left out
  /// where there is no room for it.
  final String? about;

  const RepairStepPage({
    super.key,
    required this.title,
    this.under,
    required this.step,
    this.steps = 3,
    required this.label,
    required this.child,
    this.bar,
    this.about,
  });

  static EdgeInsets sides(BuildContext context) => SkySheetPage.sides(context);

  @override
  Widget build(BuildContext context) {
    // On a phone on its side the step stands beside the title.
    final low = MediaQuery.sizeOf(context).height < AppRepair.lowScreen;
    return SkySheetPage(
      title: (_, ink) => SkyTitle(title, under: under, ink: ink),
      beside: low ? _lowWords : null,
      below: (context, ink) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!low)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppRepair.stepTop - (AppSize.minTap - AppRepair.back) / 2,
                AppSpacing.page,
                0,
              ),
              child: about == null ? _words(ink) : _wordsAbout(ink),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppRepair.barsTop,
              AppSpacing.page,
              0,
            ),
            child: StepBars(step: step, steps: steps, ink: ink),
          ),
        ],
      ),
      bar: bar,
      child: child,
    );
  }

  Widget _words(SkyInk ink) =>
      StepWords(step: step, steps: steps, label: label, ink: ink);

  Widget _lowWords(BuildContext context, SkyInk ink) {
    if (about == null || MediaQuery.sizeOf(context).width < AppSell.aboutWide) {
      return _words(ink);
    }
    return Row(
      children: [
        _aboutWords(context, ink),
        const SizedBox(width: AppSell.aboutGap),
        _words(ink),
      ],
    );
  }

  Widget _wordsAbout(SkyInk ink) => LayoutBuilder(
    builder: (context, box) {
      final scaler = MediaQuery.textScalerOf(context);
      final step = StepWords.widthOf(
        context,
        step: this.step,
        steps: steps,
        label: label,
      );
      final name = labelWidth(
        context,
        about!,
        AppRepair.stepWords(context.text, ink.words),
        scaler,
      );
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: _words(ink)),
          if (step + AppSell.aboutGap + name.ceil() <= box.maxWidth)
            _aboutWords(context, ink),
        ],
      );
    },
  );

  Widget _aboutWords(BuildContext context, SkyInk ink) => Text(
    about!,
    maxLines: 1,
    style: AppRepair.stepWords(
      context.text,
      ink.words.withValues(alpha: AppRepair.stepQuiet),
    ),
  );
}

/// "Step 2 of 4 · Model".
class StepWords extends StatelessWidget {
  final int step;
  final int steps;
  final String label;
  final SkyInk ink;

  const StepWords({
    super.key,
    required this.step,
    required this.steps,
    required this.label,
    required this.ink,
  });

  static String _step(int step, int steps) => 'Step $step of $steps · ';

  static double widthOf(
    BuildContext context, {
    required int step,
    required int steps,
    required String label,
  }) {
    final text = context.text;
    final ink = AppMarket.ink(text);
    final scaler = MediaQuery.textScalerOf(context);
    return (labelWidth(
              context,
              _step(step, steps),
              AppRepair.stepWords(text, ink),
              scaler,
            ) +
            labelWidth(context, label, AppRepair.stepName(text, ink), scaler))
        .ceilToDouble();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Step $step of $steps, $label',
    excludeSemantics: true,
    child: Text.rich(
      TextSpan(
        text: _step(step, steps),
        children: [
          TextSpan(
            text: label,
            style: AppRepair.stepName(context.text, ink.words),
          ),
        ],
      ),
      style: AppRepair.stepWords(
        context.text,
        ink.words.withValues(alpha: AppRepair.stepQuiet),
      ),
    ),
  );
}

/// A short bar for each step. Those that are done and the one it is at are dark.
class StepBars extends StatelessWidget {
  final int step;
  final int steps;
  final SkyInk ink;

  const StepBars({
    super.key,
    required this.step,
    required this.steps,
    required this.ink,
  });

  @override
  Widget build(BuildContext context) {
    final rest = ink.light ? AppRepair.barRest : AppRepair.barRestDark;
    return Row(
      spacing: AppRepair.barsGap,
      children: [
        for (var i = 1; i <= steps; i++)
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: i <= step
                    ? ink.marks
                    : ink.marks.withValues(alpha: rest),
                borderRadius: AppRepair.barsR,
              ),
              child: const SizedBox(height: AppRepair.bars),
            ),
          ),
      ],
    );
  }
}
