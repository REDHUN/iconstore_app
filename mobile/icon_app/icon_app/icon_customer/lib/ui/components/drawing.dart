import 'package:flutter/material.dart';

import '../../theme/theme.dart';

/// One of the app's own pictures, read no larger than it is shown. It says
/// nothing that the words beside it do not, so a screen reader skips it.
class Drawing extends StatelessWidget {
  final String asset;
  final double height;

  const Drawing(this.asset, {super.key, required this.height});

  @override
  Widget build(BuildContext context) => Image.asset(
    asset,
    height: height,
    cacheHeight: (height * MediaQuery.devicePixelRatioOf(context)).round(),
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => const SizedBox.shrink(),
  );
}

/// The card of the cart, the Seller hub and Account: white, with a soft shadow
/// and no line round it.
BoxDecoration softCard(BuildContext context, BorderRadius radius) =>
    BoxDecoration(
      color: context.colors.surface,
      borderRadius: radius,
      boxShadow: context.market.cardShadow,
    );
