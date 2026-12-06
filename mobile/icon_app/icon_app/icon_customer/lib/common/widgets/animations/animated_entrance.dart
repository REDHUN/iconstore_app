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

  /// Eased progress of the visible part of the timeline, 0 during the stagger.
  double get _progress {
    final total = (_delay + widget.duration).inMicroseconds;
    if (total == 0) return 1;
    final start = _delay.inMicroseconds / total;
    if (start >= 1) return 1;
    return Motion.enter.transform(
      ((_c.value - start) / (1 - start)).clamp(0.0, 1.0),
    );
  }

  @override
  void didUpdateWidget(covariant AnimatedEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playKey != oldWidget.playKey) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reducedMotion(context)) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = _progress;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, widget.offset * (1 - t)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
