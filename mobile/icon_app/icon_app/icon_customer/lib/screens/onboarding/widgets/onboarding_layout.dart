import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/fit_labels.dart';
import 'onboarding_scenes.dart';

/// The welcome screens on this phone: where everything is, and how the words
/// are set.
///
/// The panel does not move from page to page, so it is measured for all four
/// texts at once.
class OnboardingLayout {
  final WelcomeLayout at;

  /// A heading keeps the two lines it is written in. Where the phone's text size
  /// is too large for that, all four get the largest size that fits.
  final TextStyle heading;
  final TextScaler headingScaler;

  final TextStyle body;

  /// How wide each text is set, so that its lines are about equally long.
  final List<double> bodyWidths;

  /// Whether there is too little room for the words, and they scroll.
  final bool scrolls;

  const OnboardingLayout._({
    required this.at,
    required this.heading,
    required this.headingScaler,
    required this.body,
    required this.bodyWidths,
    required this.scrolls,
  });

  factory OnboardingLayout.of(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final inset = MediaQuery.viewPaddingOf(context);
    final width = WelcomeLayout.wordsWidth(screen, inset);

    // The phone's "bold text" makes words wider, so they are measured with it.
    TextStyle set(TextStyle style) => MediaQuery.boldTextOf(context)
        ? style.copyWith(fontWeight: FontWeight.bold)
        : style;
    final heading = set(AppWelcome.heading(context.text));
    final body = set(AppWelcome.body(context.text));

    final headingScaler = fitLabels(
      context,
      labels: onboardingScenes.expand((scene) => scene.heading.split('\n')),
      style: heading,
      room: width,
    );
    final bodyWidths = [
      for (final scene in onboardingScenes)
        evenWidth(context, scene.body, body, width: width),
    ];

    double line(TextStyle style, TextScaler scaler) =>
        scaler.scale(style.fontSize!) * style.height!;
    var highest = 0.0;
    for (final (i, scene) in onboardingScenes.indexed) {
      final lines = linesOf(
        context,
        scene.body,
        body,
        width: bodyWidths[i],
        max: 99,
      );
      highest = math.max(
        highest,
        '\n'.allMatches(scene.heading).length * line(heading, headingScaler) +
            line(heading, headingScaler) +
            AppWelcome.headingGap +
            lines * line(body, MediaQuery.textScalerOf(context)),
      );
    }
    final at = WelcomeLayout(
      screen,
      inset,
      wordsHeight: highest.ceilToDouble(),
    );
    return OnboardingLayout._(
      at: at,
      heading: heading,
      headingScaler: headingScaler,
      body: body,
      bodyWidths: bodyWidths,
      scrolls: at.words.height < highest,
    );
  }
}
