import 'package:flutter/material.dart';

import '../../../common/widgets/animations/animated_illustration.dart';
import '../../../core/colors/legacy_colors.dart';
import 'onboarding_fade_up.dart';
import 'onboarding_scenes.dart';

/// One onboarding slide: layered square illustration above staggered heading & copy.
class OnboardingScenePage extends StatelessWidget {
  final OnboardingScene scene;
  final Object playKey;

  const OnboardingScenePage({
    super.key,
    required this.scene,
    required this.playKey,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: AnimatedIllustration(
                layers: scene.layers,
                aspectRatio: 1,
                playKey: playKey,
              ),
            ),
          ),
          OnboardingFadeUp(
            playKey: playKey,
            delay: const Duration(milliseconds: 180),
            child: Text(
              scene.heading,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 29,
                height: 1.18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.9,
                color: LegacyColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 14),
          OnboardingFadeUp(
            playKey: playKey,
            delay: const Duration(milliseconds: 320),
            child: Text(
              scene.body,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
                color: LegacyColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
