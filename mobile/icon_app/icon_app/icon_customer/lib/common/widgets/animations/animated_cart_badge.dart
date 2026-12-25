import 'package:flutter/material.dart';

import '../../../core/motion.dart';
import '../../../core/theme.dart';

/// The count bubble on a cart button.
///
/// It pops when the count goes up — the only feedback some users get that
/// "Add to bag" worked — and simply disappears when the bag empties.
class AnimatedCartBadge extends StatefulWidget {
  final int count;
  final Color background;
  final Color foreground;

  const AnimatedCartBadge({
    super.key,
    required this.count,
    this.background = IconBrand.warm,
    this.foreground = LegacyColors.white,
  });

  @override
  State<AnimatedCartBadge> createState() => _AnimatedCartBadgeState();
}

class _AnimatedCartBadgeState extends State<AnimatedCartBadge>
    with SingleTickerProviderStateMixin {
  /// Built eagerly, not lazily: build() returns early at count 0, and a
  /// `late final` controller would then be created *inside* dispose().
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: Motion.micro);
  }

  @override
  void didUpdateWidget(covariant AnimatedCartBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.count > oldWidget.count) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // An empty bag needs no bubble at all: nothing is rendered, so the button
    // keeps a clean silhouette and screen readers have nothing to announce.
    if (widget.count <= 0) return const SizedBox.shrink();
    return AnimatedScale(
      scale: 1,
      duration: motionOf(context, Motion.micro),
      curve: Motion.pop,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final bump = Curves.easeOutBack.transform(_c.value);
          return Transform.scale(
            scale: 1 + bump * (1 - _c.value) * 0.6,
            child: child,
          );
        },
        child: Container(
          constraints: const BoxConstraints(minWidth: 18),
          height: 18,
          padding: const EdgeInsets.symmetric(horizontal: 5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: widget.background,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: LegacyColors.white, width: 1.5),
          ),
          child: Text(
            widget.count > 99 ? '99+' : '${widget.count}',
            style: TextStyle(
              color: widget.foreground,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}
