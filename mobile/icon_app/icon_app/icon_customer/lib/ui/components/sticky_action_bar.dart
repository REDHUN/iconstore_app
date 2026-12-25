import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_buttons.dart';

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
/// indicator.
/// ─────────────────────────────────────────────────────────────────────────────
class StickyActionBar extends StatelessWidget {
  /// The figure on the left; omitted on a screen that has nothing to price.
  final String? amount;

  /// A quiet line under the figure: "You save ₹20,000", "Incl. all taxes".
  final String? note;

  /// A label above the figure: "Total", "Your quote".
  final String? caption;

  final String actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  const StickyActionBar({
    super.key,
    this.amount,
    this.note,
    this.caption,
    required this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;

    final button = PrimaryButton(
      label: actionLabel,
      icon: actionIcon,
      onPressed: onAction,
      expand: amount == null,
    );

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(
            color: colors.borderHairline,
            width: AppSize.hairline,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16,
            AppSpacing.s12,
            AppSpacing.s16,
            AppSpacing.s12,
          ),
          child: amount == null
              ? button
              : Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (caption != null)
                            Text(caption!, style: text.caption),
                          Text(
                            amount!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.price,
                          ),
                          if (note != null)
                            Text(
                              note!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.caption.copyWith(
                                color: colors.success,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    SizedBox(width: AppSize.actionWide, child: button),
                  ],
                ),
        ),
      ),
    );
  }
}
