import 'package:flutter/material.dart';

import '../../../core/colors/legacy_colors.dart';
import '../../../core/motion.dart';

/// Slim progress bar shown beneath the splash mark when startup runs slow.
class SplashWaitBar extends StatelessWidget {
  final bool visible;
  final bool still;

  const SplashWaitBar({super.key, required this.visible, required this.still});

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: motionOf(context, Motion.micro),
      child: SizedBox(
        width: 104,
        height: 3,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: still ? 0.35 : null,
            minHeight: 3,
            backgroundColor: LegacyColors.accentSoft,
            valueColor: const AlwaysStoppedAnimation(LegacyColors.primary),
          ),
        ),
      ),
    );
  }
}
