import 'package:flutter/material.dart';

import '../../../theme/theme.dart';

/// The slim line shown under the logo when the app takes long to start.
class SplashWaitBar extends StatelessWidget {
  final bool visible;
  final bool still;

  const SplashWaitBar({super.key, required this.visible, required this.still});

  @override
  Widget build(BuildContext context) {
    final round = BorderRadius.circular(AppSplash.line.height);
    return ExcludeSemantics(
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: AppMotion.of(context, AppMotion.micro),
        child: SizedBox.fromSize(
          size: AppSplash.line,
          // Not there until it is needed: it moves without end, and would keep
          // the phone drawing for nobody.
          child: !visible
              ? null
              : ClipRRect(
                  borderRadius: round,
                  child: LinearProgressIndicator(
                    value: still ? AppSplash.lineStill : null,
                    minHeight: AppSplash.line.height,
                    borderRadius: round,
                    backgroundColor: AppSplash.lineTrack,
                    valueColor: const AlwaysStoppedAnimation(
                      AppSplash.lineMark,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
