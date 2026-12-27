import 'package:flutter/material.dart';

import '../../theme/theme.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The clock behind a carousel that moves by itself.
///
/// One set of rules for the banner row and the hero cards, because a shopper
/// should not have to learn two:
///
/// * it does not run at all under reduced motion, or with nothing to move to;
/// * it stops while a finger is on the carousel, and lifting the finger gives
///   whatever is showing its full hold again;
/// * it stands still behind another tab or another page ([TickerMode]).
///
/// Built on an [AnimationController] rather than a timer so that the bar which
/// shows how long is left *is* the clock, and cannot drift from it.
/// ─────────────────────────────────────────────────────────────────────────────
mixin AutoAdvance<T extends StatefulWidget>
    on State<T>, SingleTickerProviderStateMixin<T> {
  /// How many slides there are. One slide is not a carousel.
  int get slideCount;

  /// How long each slide is held.
  Duration get slideHold;

  /// Moves to the next slide.
  void advance();

  late final AnimationController _clock;
  bool _running = false;
  bool _held = false;

  /// How much of the hold has passed, or null when the carousel is not moving
  /// by itself and there is nothing to count.
  Animation<double>? get slideProgress => _running ? _clock : null;

  @override
  void initState() {
    super.initState();
    _clock = AnimationController(vsync: this, duration: slideHold)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted && !_held) {
          advance();
        }
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Decided here rather than in initState because it depends on MediaQuery,
    // and a shopper can turn "remove animations" on while the app is open.
    _decide();
  }

  @override
  void didUpdateWidget(T oldWidget) {
    super.didUpdateWidget(oldWidget);
    _clock.duration = slideHold;
    _decide();
  }

  void _decide() {
    final run = !context.reducedMotion && slideCount > 1;
    if (run == _running) return;
    _running = run;
    if (run) {
      restartClock();
    } else {
      _clock
        ..stop()
        ..value = 0;
    }
  }

  /// Gives the slide that is showing its full hold.
  void restartClock() {
    if (_running && !_held) _clock.forward(from: 0);
  }

  void _hold() {
    _held = true;
    _clock.stop();
  }

  void _release() {
    _held = false;
    restartClock();
  }

  /// Wraps the part a finger can rest on.
  Widget holdWhileTouched(Widget child) => Listener(
    onPointerDown: (_) => _hold(),
    onPointerUp: (_) => _release(),
    onPointerCancel: (_) => _release(),
    child: child,
  );

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }
}
