import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_buttons.dart';

/// The foot of a page where something is paid for: what it is, what it costs, and
/// the button that goes on. Select Services has it, and the cart.
class AmountBar extends StatelessWidget {
  /// "2 repairs", "Total".
  final String label;
  final String amount;

  /// The word of the button, and how wide it is beside the amount.
  final String action;
  final double? actionWidth;

  /// Null while there is nothing to go on with.
  final VoidCallback? onPressed;

  /// Of the amount, on a page that is drawn with another.
  final TextStyle? amountStyle;

  const AmountBar({
    super.key,
    required this.label,
    required this.amount,
    required this.action,
    this.actionWidth,
    required this.onPressed,
    this.amountStyle,
  });

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final inset = MediaQuery.paddingOf(context);
    final style = amountStyle ?? AppRepair.barTotal(text);
    final roomy =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) /
            style.fontSize! >
        AppRepair.roomyScale;
    // Read out by itself when it changes.
    final words = Semantics(
      liveRegion: true,
      label: '$label, $amount',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, maxLines: 1, style: AppRepair.barCount(text)),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(amount, maxLines: 1, style: style),
          ),
        ],
      ),
    );
    final button = PrimaryButton(
      label: action,
      onPressed: onPressed,
      height: AppRepair.barButton.height,
      radius: AppRepair.barButtonR,
      color: context.market.fill,
      restColor: AppRepair.rest(context.colors),
      restLabelColor: AppRepair.small(text).color,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.surface,
        boxShadow: AppRepair.barShadow(context.colors),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page + inset.left,
          AppRepair.barPad,
          AppSpacing.page + inset.right,
          AppRepair.barPad + inset.bottom,
        ),
        child: roomy
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  words,
                  const SizedBox(height: AppSpacing.s8),
                  button,
                ],
              )
            : Row(
                children: [
                  Expanded(child: words),
                  const SizedBox(width: AppRepair.barGap),
                  SizedBox(
                    width: actionWidth ?? AppRepair.barButton.width,
                    child: button,
                  ),
                ],
              ),
      ),
    );
  }
}
