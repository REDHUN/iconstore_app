import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../state/cart_state.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';

/// Minus, the quantity and plus on one pill, for a phone in the cart.
class QtyStepper extends StatelessWidget {
  final int qty;
  final ValueChanged<int> onChanged;

  const QtyStepper({super.key, required this.qty, required this.onChanged});

  Widget _step(
    BuildContext context,
    AppGlyph glyph,
    String label,
    int to, {
    required bool enabled,
  }) => AppPressable(
    onTap: enabled
        ? () {
            AppHaptics.tap();
            onChanged(to);
          }
        : null,
    semanticLabel: label,
    enforceMinTap: false,
    child: SizedBox.square(
      dimension: AppCart.step,
      child: Center(
        child: AppIcon(
          glyph,
          size: AppCart.stepIcon,
          color: enabled
              ? context.market.mark
              : AppCart.stepOff(context.colors),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppCart.stepper(context.colors),
      borderRadius: AppRadius.chipR,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _step(context, AppGlyph.minus, 'Fewer', qty - 1, enabled: qty > 1),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: AppCart.stepNumber),
          // On its own, or the number is read out with the page and not here.
          child: Semantics(
            container: true,
            child: Text(
              '$qty',
              textAlign: TextAlign.center,
              style: AppCart.number(context.text),
            ),
          ),
        ),
        _step(
          context,
          AppGlyph.plus,
          'More',
          qty + 1,
          enabled: qty < CartState.maxQty,
        ),
      ],
    ),
  );
}
