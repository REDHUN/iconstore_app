import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_glyph.dart';
import 'app_pressable.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The one filled button: black, 54 high, 16-radius.
///
/// Disabled it goes to [AppColors.surfaceSelected] with [AppColors.textDisabled]
/// on it — still a button-shaped thing, visibly not pressable. It never
/// disappears, because a shopper who cannot continue needs to see what they
/// cannot continue with.
/// ─────────────────────────────────────────────────────────────────────────────
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  /// A glyph before the label. Decorative: the label carries the meaning.
  final IconData? icon;

  /// Puts [icon] or [glyph] after the label instead of before it: a forward arrow on a
  /// "Continue" is a direction, and a direction belongs at the end of the
  /// sentence it points past.
  final bool iconTrailing;

  /// A second line under the label, for a price or a count that belongs to the
  /// action rather than beside it.
  final String? subLabel;

  /// False to size to the label instead of filling the width.
  final bool expand;

  /// Replaces the label with a spinner and blocks the press, for a button that
  /// is waiting on the server.
  final bool busy;

  /// A look of its own, for a screen drawn with another button than the rest of
  /// the app. Left out, it is the ordinary one.
  final double height;
  final BorderRadius radius;
  final Color? color;
  final TextStyle? labelStyle;

  /// The same while it cannot be pressed.
  final Color? restColor;
  final Color? restLabelColor;

  /// One of the app's own line icons at the label, instead of [icon].
  final AppGlyph? glyph;

  /// The least room at either side of the label.
  final double side;

  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.iconTrailing = false,
    this.subLabel,
    this.expand = true,
    this.busy = false,
    this.height = AppSize.button,
    this.radius = AppRadius.buttonR,
    this.color,
    this.labelStyle,
    this.restColor,
    this.restLabelColor,
    this.glyph,
    this.side = AppSpacing.s20,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final enabled = onPressed != null && !busy;

    final fg = enabled
        ? colors.onActionPrimary
        : restLabelColor ?? colors.textDisabled;

    // Slightly smaller rather than cut: at a large text setting the end of
    // "Continue with 128 GB" is the part that says what is being continued
    // with. On its own it also stays within the height of the button.
    final words = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        label,
        maxLines: 1,
        style: (labelStyle ?? text.button).copyWith(color: fg),
      ),
    );

    final Widget body = busy
        ? SizedBox(
            height: AppSize.icon,
            width: AppSize.icon,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (glyph != null && !iconTrailing) ...[
                AppIcon(glyph!, size: AppSize.icon, color: fg),
                const SizedBox(width: AppSpacing.s8),
              ],
              if (icon != null && !iconTrailing) ...[
                Icon(icon, size: AppSize.icon, color: fg),
                const SizedBox(width: AppSpacing.s8),
              ],
              Flexible(
                child: subLabel == null
                    ? words
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          words,
                          Text(
                            subLabel!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.caption.copyWith(
                              color: enabled
                                  ? colors.textOnInverseMuted
                                  : colors.textDisabled,
                            ),
                          ),
                        ],
                      ),
              ),
              if (icon != null && iconTrailing) ...[
                const SizedBox(width: AppSpacing.s8),
                Icon(icon, size: AppSize.icon, color: fg),
              ],
              if (glyph != null && iconTrailing) ...[
                const SizedBox(width: AppSpacing.s8),
                AppIcon(glyph!, size: AppSize.icon, color: fg),
              ],
            ],
          );

    return AppPressable(
      onTap: enabled ? onPressed : null,
      semanticLabel: subLabel == null ? label : '$label, $subLabel',
      enforceMinTap: false,
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.press),
        curve: AppMotion.curve,
        height: height,
        width: expand ? double.infinity : null,
        padding: EdgeInsets.symmetric(horizontal: side),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled
              ? color ?? colors.actionPrimary
              : restColor ?? colors.surfaceSelected,
          borderRadius: radius,
        ),
        child: body,
      ),
    );
  }
}

/// The outlined button: the same shape, a hairline instead of a fill.
///
/// Used beside a [PrimaryButton] where two actions sit together and only one of
/// them is the one to take.
class SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  const SecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.expand = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onPressed != null;
    final fg = enabled ? colors.textPrimary : colors.textDisabled;

    return AppPressable(
      onTap: onPressed,
      semanticLabel: label,
      enforceMinTap: false,
      child: Container(
        height: AppSize.button,
        width: expand ? double.infinity : null,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.buttonR,
          border: Border.all(
            color: enabled ? colors.border : colors.borderHairline,
            width: AppSize.hairline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: AppSize.icon, color: fg),
              const SizedBox(width: AppSpacing.s8),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.button.copyWith(color: fg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// An underlined text link: "What does Renewed mean?", "Grade guide",
/// "Change model".
///
/// 44 high rather than 48. A link sits inside running text, and a 48 dp row
/// would push the paragraph apart; 44 clears iOS's floor and is the one place
/// in the app that takes the smaller target.
class TextAction extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? trailingIcon;

  /// Bronze instead of black, for a link that belongs to the iCON Renewed
  /// programme rather than to the page.
  final bool accent;

  const TextAction({
    super.key,
    required this.label,
    this.onPressed,
    this.trailingIcon,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fg = onPressed == null
        ? colors.textDisabled
        : accent
        ? colors.accent
        : colors.textPrimary;

    return AppPressable(
      onTap: onPressed,
      semanticLabel: label,
      enforceMinTap: false,
      child: SizedBox(
        height: AppSize.minTapText,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.buttonSmall.copyWith(
                  color: fg,
                  decoration: TextDecoration.underline,
                  decorationColor: fg,
                ),
              ),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: AppSpacing.s4),
              Icon(trailingIcon, size: AppSize.iconSm, color: fg),
            ],
          ],
        ),
      ),
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// A 44 px circle with a hairline edge: back, share, wishlist, cart, bell.
///
/// Painted at 44 and tapped at 48 — [AppPressable] pads the hit area out, so
/// the circles can sit close together in a header without the taps overlapping
/// the way the paint suggests they might.
///
/// [count] puts a numeral on it (the cart) and [dot] puts a plain mark (the
/// bell, which has news but no number). The count reaches the screen reader as
/// part of the label — "Cart, 2 items" — so it is not a visual-only cue.
/// ─────────────────────────────────────────────────────────────────────────────
class IconCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;

  /// What a screen reader announces. Required: the glyph says nothing to it.
  final String semanticLabel;

  /// A badge count. Zero or null draws no badge. Over 99 reads "99+".
  final int? count;

  /// An unnumbered mark, for "there is something new here".
  final bool dot;

  /// Filled black instead of outlined, for the one circle on a screen that is
  /// the action rather than an option.
  final bool filled;

  const IconCircleButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    this.onPressed,
    this.count,
    this.dot = false,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final n = count ?? 0;
    final label = n > 0
        ? '$semanticLabel, $n ${n == 1 ? 'item' : 'items'}'
        : dot
        ? '$semanticLabel, new'
        : semanticLabel;

    return AppPressable(
      onTap: onPressed,
      semanticLabel: label,
      child: Center(
        child: SizedBox(
          height: AppSize.iconCircle,
          width: AppSize.iconCircle,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: filled ? colors.actionPrimary : colors.surface,
                  shape: BoxShape.circle,
                  border: filled
                      ? null
                      : Border.all(
                          color: colors.border,
                          width: AppSize.hairline,
                        ),
                ),
                child: Center(
                  child: Icon(
                    icon,
                    size: AppSize.icon,
                    color: filled ? colors.onActionPrimary : colors.textPrimary,
                  ),
                ),
              ),
              if (n > 0)
                Positioned(top: -2, right: -2, child: CountBadge(count: n)),
              if (n <= 0 && dot)
                const Positioned(top: 2, right: 2, child: NewDot()),
            ],
          ),
        ),
      ),
    );
  }
}

/// The unnumbered mark on a header icon: there is something new here.
class NewDot extends StatelessWidget {
  const NewDot({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      height: 8,
      width: 8,
      decoration: BoxDecoration(
        color: colors.accent,
        shape: BoxShape.circle,
        border: Border.all(color: colors.surface, width: AppSize.hairline),
      ),
    );
  }
}

/// The numeral on a cart or wishlist icon. It animates its own value change
/// so a tap on "Add to cart" is visibly acknowledged up in the header.
class CountBadge extends StatelessWidget {
  final int count;
  const CountBadge({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedSwitcher(
      duration: AppMotion.of(context, AppMotion.micro),
      switchInCurve: AppMotion.curvePop,
      transitionBuilder: (child, animation) =>
          ScaleTransition(scale: animation, child: child),
      child: Container(
        key: ValueKey(count),
        constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          // Accent, matching the unnumbered dot on the bell beside it: the two
          // marks on the header mean the same thing — "there is something
          // here" — so they are the same colour. In `actionPrimary` the badge
          // went white on the navy masthead and read as a chip, not a mark.
          color: colors.accent,
          borderRadius: AppRadius.chipR,
          border: Border.all(color: colors.surface, width: 1.5),
        ),
        child: Text(
          count > 99 ? '99+' : '$count',
          style: context.text.badge.copyWith(color: colors.onAccent),
        ),
      ),
    );
  }
}
