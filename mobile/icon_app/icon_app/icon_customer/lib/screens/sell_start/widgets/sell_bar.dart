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

  /// The words of a light button at the left of it, as wide as it is.
  final String? beside;
  final VoidCallback? onBeside;

  const SellBar({
    super.key,
    required this.label,
    this.arrow = false,
    this.busy = false,
    required this.onPressed,
    this.under,
    this.onUnder,
    this.beside,
    this.onBeside,
  });

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    final main = PrimaryButton(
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
    final button = beside == null
        ? main
        : Row(
            spacing: AppSell.besideGap,
            children: [
              Expanded(child: _beside(context)),
              Expanded(child: main),
            ],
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

  Widget _beside(BuildContext context) => AppPressable(
    onTap: onBeside,
    semanticLabel: beside,
    child: Container(
      height: AppSell.button,
      padding: AppSell.besidePad,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppSell.pale(context.colors),
        borderRadius: AppSell.buttonR,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          beside!,
          maxLines: 1,
          style: AppSell.besideWords(context.text, on: onBeside != null),
        ),
      ),
    ),
  );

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
