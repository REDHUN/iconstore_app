import 'package:flutter/material.dart';

import '../../../core/colors/legacy_colors.dart';

/// The animated wordmark GIF, or the static logo mark under reduced motion.
class SplashMark extends StatelessWidget {
  final String assetPath;
  final double width;
  final bool still;

  const SplashMark({
    super.key,
    required this.assetPath,
    required this.width,
    required this.still,
  });

  @override
  Widget build(BuildContext context) {
    if (still) {
      return Image.asset(
        'assets/branding/icon_logo.png',
        width: width * 0.72,
        filterQuality: FilterQuality.high,
        color: LegacyColors.primary,
        semanticLabel: 'iCON',
      );
    }
    return Image.asset(
      assetPath,
      width: width,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
  }
}
