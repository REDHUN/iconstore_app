import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/motion.dart';

/// How a layer keeps moving once it has arrived.
enum LayerLoop {
  /// Stays where the entrance left it.
  none,

  /// Rises and falls — phones, tags, anything "weightless".
  float,

  /// A slow circular drif, for sparkles and decorative shapes.
  drift,

  /// Rotates slowly in place: rings, dashed circles, gears.
  spin,

  /// Breathes: scale pulses a few percent. Shields, badges, glows.
  pulse,
}

/// How a layer arrives.
enum LayerEntrance { fade, rise, fall, scale, slideLeft, slideRight }

/// One independently animated piece of an illustration.
///
/// Illustrations are authored as separate SVG files per layer (see
/// `tool/generate_illustrations.py`) precisely so each piece can carry its own
/// entrance and its own loop.
@immutable
class IllustrationLayer {
  /// Asset path, e.g. `assets/illustrations/onboarding/char_welcome.svg`.
  final String asset;

  /// Position of the layer's centre inside the illustration box, in fractions
  /// of its width and height. (0.5, 0.5) is dead centre.
  final Offset center;

  /// Width as a fraction of the illustration box; height follows the SVG.
  final double widthFactor;

  final LayerEntrance entrance;
  final LayerLoop loop;

  /// Delay before this layer enters, as a fraction of the entrance timeline.
  final double delay;

  /// Amplitude of the loop, in fractions of the illustration's short side.
  final double amplitude;

  /// Phase offset so sibling layers do not move in lockstep.
  final double phase;

  final double rotation;
  final double opacity;

  /// What scaling and rotation turn around, in fractions of this layer's own
  /// box. Null means its centre.
  ///
  /// It matters for a layer cut out of a whole scene: such a file keeps the
  /// scene's viewBox so the piece stays registered with the rest, which leaves
  /// the drawn shape far from the file's centre. Pointing [pivot] at the shape
  /// makes it grow and turn in place instead of swinging about the canvas.
  final Offset? pivot;

  const IllustrationLayer(
    this.asset, {
    this.center = const Offset(0.5, 0.5),
    this.widthFactor = 1,
    this.entrance = LayerEntrance.fade,
    this.loop = LayerLoop.none,
    this.delay = 0,
    this.amplitude = 0.02,
    this.phase = 0,
    this.rotation = 0,
    this.opacity = 1,
    this.pivot,
  });

  /// [pivot] as the alignment `Transform` wants.
  Alignment get pivotAlignment => pivot == null
      ? Alignment.center
      : Alignment(pivot!.dx * 2 - 1, pivot!.dy * 2 - 1);
}

/// Composes layered SVGs into one illustration with staggered entrances and
/// gentle, independent loops.
///
/// The loop controller is driven by [TickerMode], so an illustration on a
/// screen that has been pushed away stops consuming frames. When the platform
/// asks for reduced motion, layers are drawn in their resting position and
/// nothing animates.
class AnimatedIllustration extends StatefulWidget {
  final List<IllustrationLayer> layers;

  /// Aspect ratio of the illustration box (width / height).
  final double aspectRatio;

  /// Replays the entrance whenever this value changes — used by the onboarding
  /// pager so an illustration performs again when its page comes back.
  final Object? playKey;

  /// Set false to skip the entrance and draw the resting composition.
  final bool animateEntrance;

  const AnimatedIllustration({
    super.key,
    required this.layers,
    this.aspectRatio = 1,
    this.playKey,
    this.animateEntrance = true,
  });

  @override
  State<AnimatedIllustration> createState() => _AnimatedIllustrationState();
}

class _AnimatedIllustrationState extends State<AnimatedIllustration>
    with TickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: Motion.illustration,
  );
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: Motion.loopSlow,
  );

  bool _looping = false;

  @override
  void initState() {
    super.initState();
    if (widget.animateEntrance) {
      _entrance.forward();
    } else {
      _entrance.value = 1;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The entrance was already frozen under reduced motion, but the ambient
    // drift underneath it kept running for the life of the screen — the empty
    // state and the success view both park on one, so the setting was being
    // ignored on exactly the screens that sit still longest. The composition
    // holds at the start of its cycle, which is the resting pose the layers
    // were authored around.
    final shouldLoop = reducedMotion(context) == false;
    if (shouldLoop == _looping) return;
    _looping = shouldLoop;
    if (shouldLoop) {
      _loop.repeat();
    } else {
      _loop.stop();
      _loop.value = 0;
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedIllustration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playKey != oldWidget.playKey && widget.animateEntrance) {
      _entrance.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = reducedMotion(context);
    if (still && _entrance.value != 1) _entrance.value = 1;

    return AspectRatio(
      aspectRatio: widget.aspectRatio,
      child: LayoutBuilder(
        builder: (context, box) {
          final short = math.min(box.maxWidth, box.maxHeight);
          return RepaintBoundary(
            child: AnimatedBuilder(
              animation: Listenable.merge([_entrance, _loop]),
              builder: (context, _) => Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final layer in widget.layers)
                    _buildLayer(layer, box.biggest, short, still),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLayer(
    IllustrationLayer layer,
    Size box,
    double short,
    bool still,
  ) {
    // Entrance: each layer owns a slice of the timeline starting at its delay.
    final start = layer.delay.clamp(0.0, 0.85);
    final t = still
        ? 1.0
        : Curves.easeOutCubic.transform(
            ((_entrance.value - start) / (1 - start)).clamp(0.0, 1.0),
          );

    var dx = 0.0, dy = 0.0, scale = 1.0, spin = layer.rotation;
    switch (layer.entrance) {
      case LayerEntrance.fade:
        break;
      case LayerEntrance.rise:
        dy = (1 - t) * short * 0.14;
        break;
      case LayerEntrance.fall:
        dy = -(1 - t) * short * 0.14;
        break;
      case LayerEntrance.scale:
        scale = 0.72 + 0.28 * t;
        break;
      case LayerEntrance.slideLeft:
        dx = -(1 - t) * short * 0.22;
        break;
      case LayerEntrance.slideRight:
        dx = (1 - t) * short * 0.22;
        break;
    }

    // Loop: layered on top of the entrance, never fighting it.
    if (!still) {
      final a = layer.amplitude * short;
      final turn = (_loop.value + layer.phase) * 2 * math.pi;
      switch (layer.loop) {
        case LayerLoop.none:
          break;
        case LayerLoop.float:
          dy += math.sin(turn) * a * t;
          break;
        case LayerLoop.drift:
          dx += math.cos(turn) * a * t;
          dy += math.sin(turn) * a * 0.75 * t;
          break;
        case LayerLoop.spin:
          spin += turn * t;
          break;
        case LayerLoop.pulse:
          scale *= 1 + math.sin(turn) * 0.045 * t;
          break;
      }
    }

    final width = box.width * layer.widthFactor;
    return Positioned(
      left: box.width * layer.center.dx - width / 2 + dx,
      top: box.height * layer.center.dy + dy,
      child: FractionalTranslation(
        translation: const Offset(0, -0.5),
        child: Opacity(
          opacity: (layer.opacity * t).clamp(0.0, 1.0),
          child: Transform.rotate(
            angle: spin,
            alignment: layer.pivotAlignment,
            child: Transform.scale(
              scale: scale,
              alignment: layer.pivotAlignment,
              child: SvgPicture.asset(layer.asset, width: width),
            ),
          ),
        ),
      ),
    );
  }
}
