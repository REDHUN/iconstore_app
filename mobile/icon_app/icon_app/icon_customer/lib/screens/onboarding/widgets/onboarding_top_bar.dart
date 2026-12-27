import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_pressable.dart';

/// The logo, and Skip on every page but the last.
class OnboardingTopBar extends StatelessWidget {
  final VoidCallback onSkip;
  final bool showSkip;

  /// When a screen reader comes to the logo and to Skip.
  final double logoOrder;
  final double skipOrder;

  const OnboardingTopBar({
    super.key,
    required this.onSkip,
    required this.showSkip,
    required this.logoOrder,
    required this.skipOrder,
  });

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Semantics(
        sortKey: OrdinalSortKey(logoOrder),
        child: Image.asset(
          'assets/branding/icon_logo.png',
          height: AppWelcome.logoHeight,
          filterQuality: FilterQuality.medium,
          color: AppWelcome.ink,
          semanticLabel: 'iCON',
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      ),
      const Spacer(),
      Semantics(
        sortKey: OrdinalSortKey(skipOrder),
        child: IgnorePointer(
          ignoring: !showSkip,
          child: AnimatedSwitcher(
            duration: AppMotion.of(context, AppMotion.micro),
            // Without keys of their own the one that goes would not fade.
            child: KeyedSubtree(
              key: ValueKey(showSkip),
              child: showSkip ? _Skip(onSkip) : const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    ],
  );
}

class _Skip extends StatelessWidget {
  final VoidCallback onPressed;
  const _Skip(this.onPressed);

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: onPressed,
    semanticLabel: 'Skip',
    // The pill is lower than what can be tapped.
    child: Center(
      widthFactor: 1,
      heightFactor: 1,
      child: Container(
        height: AppWelcome.skipHeight,
        padding: AppWelcome.skipPad,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppWelcome.skipGround,
          borderRadius: AppRadius.chipR,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('Skip', style: AppWelcome.skip(context.text)),
        ),
      ),
    ),
  );
}
