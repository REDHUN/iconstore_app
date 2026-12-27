import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/design.dart';
import '../../../state/cart_state.dart';
import '../../../theme/theme.dart';

/// Minus / quantity / plus stepper for a cart item line.
class QtyStepper extends StatelessWidget {
  final int qty;
  final ValueChanged<int> onChanged;

  const QtyStepper({super.key, required this.qty, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);

    Widget step(IconData icon, String label, int to, {required bool enabled}) =>
        Semantics(
          button: true,
          enabled: enabled,
          label: label,
          child: Material(
            color: AppPalette.transparent,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: enabled
                  ? () {
                      AppHaptics.tap();
                      onChanged(to);
                    }
                  : null,
              child: SizedBox(
                width: IconSize.minTap,
                height: IconSize.minTap,
                child: Icon(
                  icon,
                  size: IconSize.icon,
                  color: enabled ? context.colors.mainInk : d.border,
                ),
              ),
            ),
          ),
        );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        step(Icons.remove_rounded, 'Fewer', qty - 1, enabled: qty > 1),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: IconSpace.section),
          child: Text(
            '$qty',
            textAlign: TextAlign.center,
            style: context.iconType.product.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        step(
          Icons.add_rounded,
          'More',
          qty + 1,
          enabled: qty < CartState.maxQty,
        ),
      ],
    );
  }
}
