import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';

/// The bar at the foot of a page that sells a phone, with the button that goes on.
class SellBar extends StatelessWidget {
  final String label;

  /// An arrow after the words.
  final bool arrow;
  final bool busy;

  /// Null while there is nothing to go on with: the words say what is missing.
  final VoidCallback? onPressed;

  /// The words of a quiet button that belongs to it.
  final String? under;
  final VoidCallback? onUnder;

  const SellBar({
    super.key,
    required this.label,
    this.arrow = false,
    this.busy = false,
    required this.onPressed,
    this.under,
    this.onUnder,
  });

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    final button = PrimaryButton(
      label: label,
      glyph: arrow ? AppGlyph.arrowRight : null,
      iconTrailing: arrow,
      busy: busy,
      onPressed: onPressed,
      height: AppSell.button,
      radius: AppSell.buttonR,
      color: context.market.fill,
      restColor: AppRepair.rest(context.colors),
      restLabelColor: AppRepair.small(context.text).color,
    );
    // A phone on its side has no room for one over the other.
    final low = MediaQuery.sizeOf(context).height < AppRepair.lowScreen;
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
          (under == null || low ? AppRepair.barPad : AppSell.underTop) +
              inset.bottom,
        ),
        child: under == null
            ? button
            : low
            ? Row(
                children: [
                  _under(context),
                  Expanded(child: button),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  button,
                  const SizedBox(height: AppSell.underTop),
                  _under(context),
                ],
              ),
      ),
    );
  }

  Widget _under(BuildContext context) => AppPressable(
    onTap: onUnder,
    semanticLabel: under,
    child: Padding(
      padding: AppSell.underPad,
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          under!,
          textAlign: TextAlign.center,
          style: AppSell.underWords(context.text),
        ),
      ),
    ),
  );
}
