import 'package:flutter/material.dart';

import '../../../core/motion.dart';

/// Fades and lifts a block in after [delay], replaying whenever [playKey] changes.
/// Keeps a local AnimationController strictly for visual entrance timing.
class OnboardingFadeUp extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Object playKey;

  const OnboardingFadeUp({
    super.key,
    required this.child,
    required this.delay,
    required this.playKey,
  });

  @override
  State<OnboardingFadeUp> createState() => _OnboardingFadeUpState();
}

class _OnboardingFadeUpState extends State<OnboardingFadeUp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.delay + Motion.card)
      ..forward();
  }

  double get _progress {
    final total = (widget.delay + Motion.card).inMicroseconds;
    if (total == 0) return 1;
    final start = widget.delay.inMicroseconds / total;
    if (start >= 1) return 1;
    return Motion.enter.transform(
      ((_c.value - start) / (1 - start)).clamp(0.0, 1.0),
    );
  }

  @override
  void didUpdateWidget(covariant OnboardingFadeUp oldWidget) {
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
            offset: Offset(0, 16 * (1 - t)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
