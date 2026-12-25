import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/motion.dart';
import '../../../core/theme.dart';

/// The heart on a product card.
///
/// Favouriting overshoots to 1.3 and settles; un-favouriting just fades the
/// fill out, because taking something away should not celebrate itself.
class AnimatedFavouriteButton extends StatefulWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final double size;
  final Color background;

  /// The smallest the touch area may be, however small the circle is painted.
  /// Matches `IconSize.minTap`, named here rather than imported so this
  /// animation widget keeps its single dependency on the theme.
  final double minTapSize;

  const AnimatedFavouriteButton({
    super.key,
    required this.value,
    this.onChanged,
    this.size = 38,
    this.minTapSize = 48,
    this.background = LegacyColors.white,
  });

  @override
  State<AnimatedFavouriteButton> createState() =>
      _AnimatedFavouriteButtonState();
}

class _AnimatedFavouriteButtonState extends State<AnimatedFavouriteButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Motion.micro,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _tap() {
    if (widget.onChanged == null) return;
    final next = !widget.value;
    if (next) {
      HapticFeedback.lightImpact();
      _c.forward(from: 0);
    }
    widget.onChanged!(next);
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.value;
    // The heart is painted small so it does not crowd the product photo, but a
    // 32dp circle is well under the 48dp floor. Flutter will not hit-test
    // outside a render box, so the touch area has to *be* the layout box: this
    // occupies [minTapSize] and centres the painted circle in it. Callers that
    // place the heart absolutely — which is every product card — absorb the
    // difference in their own offset, so nothing on screen moves.
    final tap = widget.minTapSize > widget.size
        ? widget.minTapSize
        : widget.size;
    return Semantics(
      button: true,
      toggled: on,
      label: on ? 'Saved to wishlist' : 'Save to wishlist',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        child: SizedBox(
          width: tap,
          height: tap,
          child: Center(child: _circle(on)),
        ),
      ),
    );
  }

  Widget _circle(bool on) {
    return Container(
      width: widget.size,
      height: widget.size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: widget.background,
        shape: BoxShape.circle,
        border: Border.all(color: IconBrand.border),
      ),
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          // 0 → 1 → 0 bump, shaped so the peak lands early.
          final bump = Curves.easeOutBack.transform(_c.value);
          final scale = 1 + (bump * (1 - _c.value)) * 0.45;
          return Transform.scale(scale: scale, child: child);
        },
        child: AnimatedSwitcher(
          duration: motionOf(context, Motion.micro),
          transitionBuilder: (child, anim) =>
              ScaleTransition(scale: anim, child: child),
          child: Icon(
            on ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            key: ValueKey(on),
            size: widget.size * 0.5,
            color: on ? LegacyColors.error : IconBrand.muted,
          ),
        ),
      ),
    );
  }
}
