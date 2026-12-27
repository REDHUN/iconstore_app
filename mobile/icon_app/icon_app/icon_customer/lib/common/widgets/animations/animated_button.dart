import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/motion.dart';
import '../../../theme/theme.dart';

/// A primary button with spring press feedback and a light haptic tick.
///
/// Press scales to 96% over [Motion.feedback] and releases on an ease-out
/// quart, which reads as a physical push without the bounce getting silly.
/// Disabled buttons do not animate and do not tick.
class AnimatedPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final double pressedScale;
  final bool haptics;

  const AnimatedPressable({
    super.key,
    required this.child,
    this.onPressed,
    this.pressedScale = 0.96,
    this.haptics = true,
  });

  @override
  State<AnimatedPressable> createState() => _AnimatedPressableState();
}

class _AnimatedPressableState extends State<AnimatedPressable> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onPressed == null || _down == v) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: enabled
          ? () {
              if (widget.haptics) HapticFeedback.lightImpact();
              widget.onPressed!();
            }
          : null,
      child: AnimatedScale(
        scale: _down ? widget.pressedScale : 1,
        duration: motionOf(context, Motion.feedback),
        curve: Motion.springy,
        child: widget.child,
      ),
    );
  }
}

/// The brand's filled call-to-action: dark green pill, lime-tinted label on
/// press, spring feedback from [AnimatedPressable].
class BrandButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;
  final Color? background;
  final Color? foreground;

  const BrandButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.expand = true,
    this.background,
    this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final bg = enabled
        ? (background ?? context.colors.actionPrimary)
        : context.colors.borderHairline;
    final fg = enabled
        ? (foreground ?? context.colors.onActionPrimary)
        : context.colors.textSecondary;

    return AnimatedPressable(
      onPressed: onPressed,
      child: AnimatedContainer(
        duration: motionOf(context, Motion.micro),
        curve: Motion.enter,
        height: 56,
        width: expand ? double.infinity : null,
        padding: expand ? null : const EdgeInsets.symmetric(horizontal: 28),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: fg),
              const SizedBox(width: 10),
            ],
            // Flexible, not a bare Text: a hug-width button sets its own
            // 28dp side padding and then let the label run past the screen.
            // Any empty state with a slightly long action — "Start shopping",
            // "Browse listings" — overflowed a 320dp phone, and every label
            // overflows once the user scales their text up far enough.
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: fg,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A quiet text button for secondary actions such as Skip.
class BrandTextButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const BrandTextButton({super.key, required this.label, this.onPressed});

  @override
  Widget build(BuildContext context) => AnimatedPressable(
    onPressed: onPressed,
    pressedScale: 0.93,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: context.colors.borderHairline),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: context.colors.textPrimary,
        ),
      ),
    ),
  );
}
