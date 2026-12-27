import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_glyph.dart';
import 'app_pressable.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The bar pinned to the bottom of a buying screen: what it costs on the left,
/// the one thing to do on the right.
///
/// A hairline above it and the page's own surface behind it — not a shadow and
/// not a raised card. The price repeats here because a shopper deep in the
/// specifications has scrolled the real one away, and the decision they are
/// about to make is a decision about that number.
///
/// It sizes itself from its contents and respects the device's bottom inset,
/// so it does not clip at a large text setting or sit under the home
/// indicator. At a large text setting the button goes under the price, because
/// beside it there is room for only one of the two.
/// ─────────────────────────────────────────────────────────────────────────────
class StickyActionBar extends StatelessWidget {
  final String amount;

  /// A quiet line under the figure: "You save ₹20,000".
  final String? note;

  final String actionLabel;
  final AppGlyph? actionIcon;

  /// Null for a button that says something and does nothing: "Sold out".
  final VoidCallback? onAction;

  /// Green: the thing has been done, and tapping undoes it.
  final bool done;

  /// Waiting on the server. The label keeps its place under the spinner, so the
  /// button does not change size.
  final bool busy;

  /// What a screen reader is told, when the label alone is not enough.
  final String? actionSemantics;

  const StickyActionBar({
    super.key,
    required this.amount,
    this.note,
    required this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.done = false,
    this.busy = false,
    this.actionSemantics,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final stacked = AppMasthead.scaleOf(context) > 1.15;

    final figures = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(amount, maxLines: 1, style: text.price),
        ),
        if (note != null)
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              note!,
              maxLines: 1,
              style: text.caption.copyWith(color: colors.success),
            ),
          ),
      ],
    );
    final button = _button(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(color: colors.border, width: AppSize.hairline),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.page,
            vertical: stacked ? AppSpacing.s12 : AppSpacing.s16 + 2,
          ),
          child: stacked
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    figures,
                    const SizedBox(height: AppSpacing.s8),
                    button,
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: figures),
                    const SizedBox(width: AppSpacing.s12),
                    SizedBox(
                      width:
                          AppProduct.barButton.width *
                          (MediaQuery.sizeOf(context).width /
                                  AppProduct.barWidth)
                              .clamp(0.0, 1.0),
                      child: button,
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _button(BuildContext context) {
    final colors = context.colors;
    final able = onAction != null || busy;
    final fill = !able
        ? colors.surfaceSelected
        : done
        ? colors.success
        : colors.actionPrimary;
    // "Sold out" is on a button that does nothing, but it is the news on this
    // page, so it is not in the pale ink of a disabled control.
    final ink = !able
        ? colors.textTertiary
        : done
        ? colors.surface
        : colors.onActionPrimary;

    return AppPressable(
      onTap: busy ? null : onAction,
      semanticLabel: actionSemantics ?? actionLabel,
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.press),
        curve: AppMotion.curve,
        height: AppProduct.barButton.height * AppMasthead.scaleOf(context),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: fill, borderRadius: AppRadius.chipR),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Opacity(
              opacity: busy ? 0 : 1,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (actionIcon != null) ...[
                      AppIcon(actionIcon!, size: AppSize.icon, color: ink),
                      const SizedBox(width: AppSpacing.s8 + 2),
                    ],
                    Text(
                      actionLabel,
                      maxLines: 1,
                      style: context.text.button.copyWith(color: ink),
                    ),
                  ],
                ),
              ),
            ),
            if (busy)
              SizedBox.square(
                dimension: AppSize.icon,
                child: CircularProgressIndicator(
                  strokeWidth: AppProduct.ring,
                  color: ink,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
