import 'package:flutter/material.dart';

import '../../theme/theme.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Anything a finger can press: a card, a tile, a chip, a button.
///
/// The whole surface scales to [AppMotion.pressScale] while the finger is down
/// and springs back when it lifts, which is the only press feedback in the
/// app — there is no ink splash and no shadow to lift. Under reduced motion the
/// scale is skipped entirely rather than run instantly, because a 0.97 snap
/// reads as a glitch.
///
/// It also guarantees the tap target: whatever the child paints, what accepts
/// the tap is at least [AppSize.minTap] square. That is the one thing a bare
/// [GestureDetector] cannot be trusted to do, and the reason this exists rather
/// than each card wiring its own.
/// ─────────────────────────────────────────────────────────────────────────────
class AppPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// How far the surface scales down. A large surface needs less than a small
  /// one to read as pressed, so a full-width card may pass a gentler value.
  final double scale;

  /// What a screen reader announces. Required for anything whose child is an
  /// icon or an image, which is most of them.
  final String? semanticLabel;

  /// True when this press navigates or submits, so the semantics say "button".
  final bool isButton;

  /// Whether to enforce [AppSize.minTap]. Off for a surface that is already
  /// larger, where the extra constraint would fight the layout.
  final bool enforceMinTap;

  final HitTestBehavior behavior;

  /// Told when a finger goes down on this and when it lifts or slides away, for
  /// a surface that answers a press with more than its size.
  final ValueChanged<bool>? onHighlight;

  const AppPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = AppMotion.pressScale,
    this.semanticLabel,
    this.isButton = true,
    this.enforceMinTap = true,
    this.behavior = HitTestBehavior.opaque,
    this.onHighlight,
  });

  @override
  State<AppPressable> createState() => _AppPressableState();
}

class _AppPressableState extends State<AppPressable> {
  bool _down = false;

  bool get _enabled => widget.onTap != null || widget.onLongPress != null;

  void _set(bool down) {
    if (!_enabled || _down == down) return;
    setState(() => _down = down);
    widget.onHighlight?.call(down);
  }

  @override
  Widget build(BuildContext context) {
    Widget child = widget.child;

    if (widget.enforceMinTap) {
      child = ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSize.minTap,
          minHeight: AppSize.minTap,
        ),
        child: child,
      );
    }

    // Under reduced motion the surface does not move at all: the press is
    // reported by the action it causes, not by a frame of animation.
    if (!context.reducedMotion && _enabled) {
      child = AnimatedScale(
        scale: _down ? widget.scale : 1.0,
        duration: AppMotion.press,
        curve: AppMotion.curve,
        child: child,
      );
    }

    return Semantics(
      button: widget.isButton && _enabled,
      label: widget.semanticLabel,
      enabled: _enabled,
      child: GestureDetector(
        behavior: widget.behavior,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        child: ExcludeSemantics(child: child),
      ),
    );
  }
}
