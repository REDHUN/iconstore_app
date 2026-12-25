import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_glyph.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The wishlist heart.
///
/// Painted at 32, tapped at 48. It fills and pops — 1 → 1.25 → 1 over
/// [AppMotion.micro] — because saving something is the one action in the app
/// that gets no other confirmation on screen; the card does not change, the
/// page does not move, so the heart has to answer for itself.
///
/// It sits *above* the product card rather than inside it, so a tap on the
/// heart never reaches the card's own tap and open the product page by
/// accident.
/// ─────────────────────────────────────────────────────────────────────────────
class HeartButton extends StatefulWidget {
  final bool saved;

  /// Given the new state. The caller owns the value; this widget animates it.
  final ValueChanged<bool>? onChanged;

  /// What the heart is saving, for the screen reader: "Save iPhone 15 to
  /// wishlist". Without it the announcement is just "Save to wishlist", which
  /// in a grid of twelve cards says nothing about which one.
  final String? itemName;

  /// A white disc behind the glyph, for a heart on a photograph. Off, it is the
  /// bare line heart of the design, for a corner the photograph keeps clear.
  final bool onPhoto;

  const HeartButton({
    super.key,
    required this.saved,
    this.onChanged,
    this.itemName,
    this.onPhoto = true,
  });

  @override
  State<HeartButton> createState() => _HeartButtonState();
}

class _HeartButtonState extends State<HeartButton>
    with SingleTickerProviderStateMixin {
  static const _size = 32.0;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.micro,
  );

  /// 1 → 1.25 → 1. The overshoot is the "pop"; it only runs on *saving*,
  /// because un-saving is not a thing to celebrate.
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.25), weight: 45),
    TweenSequenceItem(tween: Tween(begin: 1.25, end: 1.0), weight: 55),
  ]).animate(CurvedAnimation(parent: _controller, curve: AppMotion.curve));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _tap() {
    final next = !widget.saved;
    if (next && !context.reducedMotion) {
      _controller.forward(from: 0);
    }
    widget.onChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final name = widget.itemName;
    final enabled = widget.onChanged != null;

    final glyph = AnimatedSwitcher(
      duration: AppMotion.of(context, AppMotion.micro),
      transitionBuilder: (child, animation) =>
          ScaleTransition(scale: animation, child: child),
      child: widget.onPhoto || widget.saved
          ? Icon(
              widget.saved
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              key: ValueKey(widget.saved),
              size: widget.onPhoto ? AppSize.icon : AppSize.iconLg,
              color: widget.saved ? colors.danger : colors.textSecondary,
            )
          : const AppIcon(AppGlyph.heart, key: ValueKey(false)),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      toggled: widget.saved,
      label: [
        widget.saved ? 'Remove from wishlist' : 'Save to wishlist',
        ?name,
      ].join(', '),
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? _tap : null,
          child: SizedBox(
            height: AppSize.minTap,
            width: AppSize.minTap,
            child: Center(
              child: ScaleTransition(
                scale: _scale,
                child: Container(
                  height: _size,
                  width: _size,
                  decoration: widget.onPhoto
                      ? BoxDecoration(
                          color: colors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colors.borderHairline,
                            width: AppSize.hairline,
                          ),
                        )
                      : null,
                  child: Center(child: glyph),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
