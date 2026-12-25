import 'package:flutter/material.dart';

import '../../../common/widgets/animations/animated_button.dart';
import '../../../core/colors/legacy_colors.dart';
import '../../../core/motion.dart';

/// Top bar of the onboarding flow showing the iCON mark and conditional Skip action.
class OnboardingTopBar extends StatelessWidget {
  final VoidCallback onSkip;
  final bool showSkip;

  const OnboardingTopBar({
    super.key,
    required this.onSkip,
    required this.showSkip,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 14, 18, 0),
    child: Row(
      children: [
        Image.asset(
          'assets/branding/icon_logo.png',
          height: 22,
          filterQuality: FilterQuality.high,
          color: LegacyColors.textPrimary,
          semanticLabel: 'iCON',
        ),
        const Spacer(),
        AnimatedOpacity(
          opacity: showSkip ? 1 : 0,
          duration: motionOf(context, Motion.micro),
          child: IgnorePointer(
            ignoring: !showSkip,
            child: BrandTextButton(label: 'Skip', onPressed: onSkip),
          ),
        ),
      ],
    ),
  );
}
