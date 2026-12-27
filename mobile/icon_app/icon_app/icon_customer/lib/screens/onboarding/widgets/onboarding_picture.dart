import 'dart:async';

import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import 'onboarding_layout.dart';
import 'onboarding_scenes.dart';

/// A picture of the welcome screens. It says nothing to a screen reader, and one
/// that cannot be read is left out.
class OnboardingPicture extends StatelessWidget {
  final WelcomePart part;

  /// How wide it is shown.
  final double width;

  const OnboardingPicture({super.key, required this.part, required this.width});

  static String asset(WelcomePart part) =>
      'assets/illustrations/welcome/${part.name}.webp';

  /// Read at the size it is shown: the four people alone would be 35 MB at the
  /// size of the files.
  static ImageProvider _file(
    BuildContext context,
    WelcomePart part,
    double width,
  ) {
    final pixels = width * MediaQuery.devicePixelRatioOf(context);
    return ResizeImage.resizeIfNeeded(
      pixels < 1 ? 1 : pixels.round(),
      null,
      AssetImage(asset(part)),
    );
  }

  /// Reads the pictures of [page] now, so that they are there when it opens.
  static Future<void> prepare(BuildContext context, int page) async {
    if (page >= onboardingScenes.length) return;
    final at = OnboardingLayout.of(context).at;
    await Future.wait([
      for (final part in [
        if (page == 0) AppWelcome.background,
        ...onboardingScenes[page].parts,
      ])
        // A picture that cannot be read is also left out here.
        precacheImage(
          _file(context, part, at.place(part.place).width),
          context,
          onError: (_, _) {},
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: Image(
        image: _file(context, part, width),
        fit: BoxFit.fill,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    ),
  );
}

/// Moves its child slowly up and down while [playing].
///
/// It rests where it is when it stops, so that a page that is dragged away and
/// back does not jump.
class OnboardingFloat extends StatefulWidget {
  /// One way up or down.
  final Duration time;

  /// Where between the lowest and the highest place it begins, from 0 to 1.
  final double from;
  final double reach;
  final bool playing;
  final Widget child;

  const OnboardingFloat({
    super.key,
    required this.time,
    required this.from,
    required this.reach,
    required this.playing,
    required this.child,
  });

  @override
  State<OnboardingFloat> createState() => _OnboardingFloatState();
}

class _OnboardingFloatState extends State<OnboardingFloat>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock;
  late final Animation<double> _way;

  @override
  void initState() {
    super.initState();
    _clock = AnimationController(
      vsync: this,
      duration: widget.time,
      value: widget.from,
    );
    _way = _clock.drive(CurveTween(curve: AppWelcome.floatCurve));
    if (widget.playing) _play();
  }

  void _play() => unawaited(_clock.repeat(reverse: true));

  @override
  void didUpdateWidget(OnboardingFloat old) {
    super.didUpdateWidget(old);
    if (widget.playing == old.playing) return;
    widget.playing ? _play() : _clock.stop();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _way,
    builder: (_, child) => Transform.translate(
      offset: Offset(0, widget.reach * (1 - 2 * _way.value)),
      child: child,
    ),
    child: widget.child,
  );
}
