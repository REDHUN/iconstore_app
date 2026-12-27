import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../theme/theme.dart';

/// The soft lights the app can draw behind a phone.
enum GlowLight {
  orange('soft_orange'),
  lilac('soft_lilac'),
  green('soft_green'),
  coral('soft_coral'),
  mint('soft_mint'),

  // Never sent by the server: these belong to one block of the app each.
  /// The Sell and Exchange cards.
  warmDark('soft_warm_dark'),

  /// The 50+ checks block.
  tealDark('soft_teal_dark'),

  /// The product stage.
  blueDark('soft_blue_dark');

  const GlowLight(this._file);

  final String _file;

  String get asset => 'assets/lottie/$_file.json';

  static const _fromServer = [orange, lilac, green, coral, mint];

  /// The light a `glow` value from the API names, or null for no light.
  ///
  /// Null for a missing value (an older server), for a word this version has
  /// never heard of (a newer one), and for the app-only lights, which are drawn
  /// for a dark block and would be a smudge on a pale card.
  static GlowLight? fromServer(Object? value) {
    for (final light in _fromServer) {
      if (light.name == value) return light;
    }
    return null;
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// One slow, soft light behind its child: the only looping effect in the app.
///
/// With no [light], and with a light whose file cannot be read, this is just
/// its child. Nothing is drawn, nothing is reserved, and nothing moves.
///
/// It costs nothing when nobody can see it. The loop runs only while all four
/// of these hold, and otherwise rests on the frame it had reached:
///
/// * the phone has not asked for reduced motion ([AppMotion.loopsEnabled]);
/// * the app is in front;
/// * its tab and its route are the ones showing ([TickerMode]);
/// * some of it is on the screen.
///
/// The light is behind the child in every sense: it takes no taps, a screen
/// reader never meets it, and it repaints alone. Keep text off it — it is there
/// to lift a photograph, not to be read through.
/// ─────────────────────────────────────────────────────────────────────────────
class SoftGlow extends StatefulWidget {
  final GlowLight? light;
  final Widget child;

  /// How the light fills the box. The files are drawn at a card's proportions,
  /// so covering loses only the empty edge.
  final BoxFit fit;

  const SoftGlow({
    super.key,
    required this.light,
    required this.child,
    this.fit = BoxFit.cover,
  });

  @override
  State<SoftGlow> createState() => _SoftGlowState();
}

class _SoftGlowState extends State<SoftGlow>
    with SingleTickerProviderStateMixin {
  // Made in initState rather than on first use: a glow with no light never
  // touches it, and a late controller would then be created inside dispose.
  late final AnimationController _loop;
  late final AppLifecycleListener _lifecycle;

  /// Every scroll view this sits in, innermost first: a card in a rail can
  /// leave the screen sideways with the rail or upwards with the page.
  final _scrolls = <ScrollPosition>{};

  bool _loaded = false;
  bool _inFront = true;
  bool _onScreen = false;
  bool _measuring = false;

  @override
  void initState() {
    super.initState();
    _loop = AnimationController(vsync: this);
    final now = WidgetsBinding.instance.lifecycleState;
    _inFront = now == null || now == AppLifecycleState.resumed;
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        _inFront = state == AppLifecycleState.resumed;
        _sync();
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
    // Read here so that a rotation re-measures and the reduced-motion setting,
    // changed while the app is open, is obeyed at once.
    MediaQuery.maybeSizeOf(context);
    _sync();
    _measure();
  }

  @override
  void didUpdateWidget(SoftGlow old) {
    super.didUpdateWidget(old);
    if (old.light != widget.light) {
      _loaded = false;
      _loop
        ..stop()
        ..value = 0;
      _measure();
    }
  }

  @override
  void dispose() {
    for (final p in _scrolls) {
      p.removeListener(_measure);
    }
    _lifecycle.dispose();
    _loop.dispose();
    super.dispose();
  }

  void _follow() {
    final now = <ScrollPosition>{};
    for (
      ScrollableState? s = Scrollable.maybeOf(context);
      s != null;
      s = Scrollable.maybeOf(s.context)
    ) {
      now.add(s.position);
    }
    for (final p in _scrolls.difference(now)) {
      p.removeListener(_measure);
    }
    for (final p in now.difference(_scrolls)) {
      p.addListener(_measure);
    }
    _scrolls
      ..clear()
      ..addAll(now);
  }

  /// Works out whether any of this is on the screen, once per frame at most and
  /// after layout, when the answer is true of what is being shown.
  void _measure() {
    if (widget.light == null || _measuring) return;
    _measuring = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measuring = false;
      if (!mounted) return;
      final box = context.findRenderObject();
      final screen = MediaQuery.maybeSizeOf(context);
      if (box is! RenderBox || !box.attached || !box.hasSize) return;
      _onScreen =
          screen == null ||
          MatrixUtils.transformRect(
            box.getTransformTo(null),
            Offset.zero & box.size,
          ).overlaps(Offset.zero & screen);
      _sync();
    });
  }

  void _sync() {
    final run =
        widget.light != null &&
        _loaded &&
        _inFront &&
        _onScreen &&
        AppMotion.loopsEnabled(context);
    if (run == _loop.isAnimating) return;
    if (run) {
      _loop.repeat();
    } else {
      _loop.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final light = widget.light;
    if (light == null) return widget.child;

    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: Lottie.asset(
                  light.asset,
                  key: ValueKey(light),
                  controller: _loop,
                  fit: widget.fit,
                  addRepaintBoundary: false,
                  onLoaded: (composition) {
                    _loop.duration = composition.duration;
                    _loaded = true;
                    _measure();
                  },
                  // A light that will not load is a card without a light. It is
                  // decoration, and nobody needs telling that it is missing.
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}
