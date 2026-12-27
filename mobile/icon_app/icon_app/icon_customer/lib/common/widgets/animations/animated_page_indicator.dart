import 'package:flutter/material.dart';

import '../../../core/motion.dart';
import '../../../theme/theme.dart';

/// Page dots where the active one stretches into a pill.
///
/// Driven by a continuous page value (`PageController.page`), so the pill
/// grows and shrinks with the drag rather than snapping when the page settles.
class AnimatedPageIndicator extends StatelessWidget {
  final int count;

  /// Continuous page position, e.g. 1.4 while dragging from page 1 to 2.
  final double page;

  /// The main colour and a hairline, unless given.
  final Color? active;
  final Color? inactive;

  /// Takes only the width it needs instead of filling the row, so it can sit
  /// at one end of a bar rather than always in the middle of one.
  final bool compact;

  /// How large a dot is, how long the active one gets, and the room between
  /// two of them. Half of that room is also left at each end.
  final double size;
  final double length;
  final double gap;

  const AnimatedPageIndicator({
    super.key,
    required this.count,
    required this.page,
    this.active,
    this.inactive,
    this.compact = false,
    this.size = 7,
    this.length = 32,
    this.gap = 7,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      mainAxisAlignment: compact
          ? MainAxisAlignment.start
          : MainAxisAlignment.center,
      children: [for (var i = 0; i < count; i++) _dot(context, i)],
    );
  }

  Widget _dot(BuildContext context, int i) {
    final colors = context.colors;
    // 1 when this dot is the page, 0 when it is a page or more away.
    final t = (1 - (page - i).abs()).clamp(0.0, 1.0);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: gap / 2),
      child: Container(
        height: size,
        width: size + (length - size) * t,
        decoration: BoxDecoration(
          color: Color.lerp(
            inactive ?? colors.borderHairline,
            active ?? colors.actionPrimary,
            t,
          ),
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}

/// The same indicator for callers that only know the settled index.
class SteppedPageIndicator extends StatelessWidget {
  final int count;
  final int index;

  const SteppedPageIndicator({
    super.key,
    required this.count,
    required this.index,
  });

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < count; i++)
        AnimatedContainer(
          duration: motionOf(context, Motion.micro),
          curve: Motion.enter,
          margin: const EdgeInsets.symmetric(horizontal: 3.5),
          height: 7,
          width: i == index ? 32 : 7,
          decoration: BoxDecoration(
            color: i == index
                ? context.colors.actionPrimary
                : context.colors.borderHairline,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
    ],
  );
}
