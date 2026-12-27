import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_pressable.dart';

/// The round mark of one of several. Whoever has it tells a screen reader which
/// one is chosen.
class SellRadio extends StatelessWidget {
  final bool chosen;

  const SellRadio({super.key, required this.chosen});

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: AppMotion.of(context, AppMotion.press),
    width: AppSell.radio,
    height: AppSell.radio,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: chosen ? context.market.fill : context.colors.surface,
      border: chosen
          ? null
          : Border.all(
              color: AppSell.radioRest(context.colors),
              width: AppSell.radioLine,
            ),
    ),
    child: chosen
        ? DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.market.onFill,
            ),
            child: const SizedBox.square(dimension: AppSell.radioDot),
          )
        : null,
  );
}

/// A white card that can be chosen: then it has a line round it and a very light
/// ground. Only one of a group is.
class SellChoice extends StatelessWidget {
  final bool chosen;

  /// All that is on it, for a screen reader.
  final String label;
  final VoidCallback onTap;
  final double height;
  final EdgeInsets padding;

  /// Where [child] is, on a card that is higher than it.
  final Alignment alignment;
  final Widget child;

  const SellChoice({
    super.key,
    required this.chosen,
    required this.label,
    required this.onTap,
    required this.height,
    required this.padding,
    this.alignment = Alignment.centerLeft,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    selected: chosen,
    label: label,
    button: true,
    onTap: onTap,
    excludeSemantics: true,
    child: AppPressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.press),
        constraints: BoxConstraints(minHeight: height),
        padding: padding,
        alignment: alignment,
        decoration: BoxDecoration(
          color: chosen
              ? AppRepair.chosen(context.colors)
              : context.colors.surface,
          borderRadius: AppSell.cardR,
          boxShadow: context.market.cardShadow,
          border: chosen
              ? Border.all(
                  color: context.market.fill,
                  width: AppSell.chosenLine,
                  strokeAlign: BorderSide.strokeAlignOutside,
                )
              : null,
        ),
        child: child,
      ),
    ),
  );
}
