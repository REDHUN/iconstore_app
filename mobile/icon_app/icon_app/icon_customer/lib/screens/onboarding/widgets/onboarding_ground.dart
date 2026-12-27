import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../splash/widgets/splash_sky.dart';
import 'onboarding_picture.dart';

/// What stands still behind the pictures: the sky of the splash, in the same
/// place, and the round background with its hills and the shadow on the floor.
class OnboardingGround extends StatelessWidget {
  final WelcomeLayout at;

  const OnboardingGround({super.key, required this.at});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(gradient: AppWelcome.ground),
    child: Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: AppSplash.skyHeight(MediaQuery.sizeOf(context)),
          child: const SplashSky(fades: false),
        ),
        Positioned.fromRect(
          rect: at.place(AppWelcome.background.place),
          child: OnboardingPicture(
            part: AppWelcome.background,
            width: at.place(AppWelcome.background.place).width,
          ),
        ),
        Positioned.fromRect(
          rect: at.panel,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppWelcome.panel,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(AppRadius.sheet),
                // On its side the panel ends at the edge of the screen.
                topRight: at.sideways
                    ? Radius.zero
                    : const Radius.circular(AppRadius.sheet),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
