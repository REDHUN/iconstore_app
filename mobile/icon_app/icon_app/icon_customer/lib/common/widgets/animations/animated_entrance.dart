import 'package:flutter/material.dart';

import '../../../core/motion.dart';

/// Fades and lifts a widget into place, optionally after a stagger delay.
///
/// Used for home sections, product cards and list rows. The delay is capped
/// inside [Motion.delayFor] so the twentieth card does not arrive two seconds
/// late — a long list still feels instant.
class AnimatedEntrance extends StatefulWidget {
  final Widget child;

  /// Position in the group; delay is derived from it.
  final int index;

  /// Travel distance in logical pixels.
  final double offset;

  final Duration duration;

  /// Replays the entrance when this changes (a pull-to-refresh, say).
  final Object? playKey;

  const AnimatedEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = 18,
    this.duration = Motion.card,
    this.playKey,
  });

  @override
  State<AnimatedEntrance> createState() => _AnimatedEntranceState();
}

class _AnimatedEntranceState extends State<AnimatedEntrance>
    with SingleTickerProviderStateMixin {
  late final Duration _delay = Motion.delayFor(widget.index);

  /// The stagger lives inside the controller's own timeline rather than in a
  /// `Future.delayed`: no stray timers to leak, and nothing fires after the
  /// widget is gone.
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    // Eager: build() returns the child directly under reduced motion, and a
    // lazy controller would otherwise be created during dispose().
    _c = AnimationController(vsync: this, duration: _delay + widget.duration)
      ..forward();
  }

  /// The visible part of the timeline, eased, with the stagger held at 0.
  ///
  /// An [Interval] rather than arithmetic in a builder, so the fade below can
  /// be a [FadeTransition]: that paints through a composited opacity layer,
  /// where a plain [Opacity] widget calls `saveLayer` on every frame it is
  /// partly transparent. One card is cheap either way; a grid of them arriving
  /// at once was not.
  late final CurvedAnimation _progress = CurvedAnimation(
    parent: _c,
    curve: Interval(_staggerFraction, 1.0, curve: Motion.enter),
  );

  /// Where in the controller's timeline the visible part starts.
  double get _staggerFraction {
    final total = (_delay + widget.duration).inMicroseconds;
    if (total == 0) return 0;
    return (_delay.inMicroseconds / total).clamp(0.0, 0.99);
  }

  @override
  void didUpdateWidget(covariant AnimatedEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playKey != oldWidget.playKey) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _progress.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reducedMotion(context)) return widget.child;
    return FadeTransition(
      opacity: _progress,
      // The lift stays an AnimatedBuilder: a transform is cheap to animate,
      // and expressing it as a SlideTransition would mean a *fractional*
      // offset, which is a different distance for a tall card than for a short
      // one. 18 logical pixels is the design, whatever the card.
      child: AnimatedBuilder(
        animation: _progress,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, widget.offset * (1 - _progress.value)),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}
