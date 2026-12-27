import 'package:flutter/material.dart';

import '../../../theme/theme.dart';

/// The blue sky at the top of the splash. Its foot is clear, so it ends without
/// an edge.
///
/// It comes in from the plain ground, which is what the phone was showing until
/// then. The welcome screens have the same sky in the same place, and show it at
/// once: there is nothing [fades] could come in from.
class SplashSky extends StatelessWidget {
  static const picture = 'assets/branding/splash_sky.webp';

  final bool fades;

  const SplashSky({super.key, this.fades = true});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Image.asset(
      picture,
      // As high as its box, and on a wide, low screen beside itself again: it
      // is the same from left to right, so the joins do not show.
      fit: BoxFit.fitHeight,
      repeat: ImageRepeat.repeatX,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
      frameBuilder: (context, child, frame, _) => !fades
          ? child
          : frame == null
          ? const SizedBox.shrink()
          : TweenAnimationBuilder(
              tween: Tween<double>(begin: 0, end: 1),
              duration: AppMotion.of(context, AppSplash.skyFade),
              builder: (_, strength, child) =>
                  Opacity(opacity: strength, child: child),
              child: child,
            ),
    ),
  );
}
