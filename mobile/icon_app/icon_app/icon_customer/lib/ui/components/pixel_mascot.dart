import 'package:flutter/material.dart';

import '../../theme/theme.dart';

/// What Pixel is doing.
enum PixelPose {
  /// The base pose: Pixel waves. Used wherever Pixel is just present.
  wave,

  /// Pixel inspects a phone and a tick pops beside it, then Pixel nods. The
  /// iCON Renewed explainer: fifty quality checks, shown rather than listed.
  inspect,

  /// Pixel looks around and points. The empty-search state, where the point is
  /// aimed at the way out — "Clear 3 filters".
  point,
}

/// ─────────────────────────────────────────────────────────────────────────────
/// Pixel: a phone with a face, the one character in the app.
///
/// Pixel appears where a screen has to explain something or admit that it found
/// nothing — the Renewed explainer, an empty search — because those are the two
/// moments a shopper is most likely to leave, and a blank page gives them no
/// reason to stay.
///
/// Built from the theme's own shapes rather than painted or shipped as an
/// image, so Pixel re-themes with everything else: the body is
/// [AppColors.illustrationInk], the screen is [AppColors.surface], the
/// highlights are [AppColors.accent]. A re-brand gets a re-coloured mascot for
/// free, which an exported PNG could never do.
///
/// Decorative by default and excluded from semantics. Where Pixel is explaining
/// something, pass [semanticLabel] and the mascot gets a short description
/// instead of being invisible.
/// ─────────────────────────────────────────────────────────────────────────────
class PixelMascot extends StatefulWidget {
  final PixelPose pose;

  /// The height of the phone body. Everything else is derived from it, so one
  /// number sizes the whole character.
  final double size;

  /// A short description, for a Pixel that carries meaning. Null leaves the
  /// mascot out of the accessibility tree entirely, which is right for a Pixel
  /// that is only there to be friendly.
  final String? semanticLabel;

  const PixelMascot({
    super.key,
    this.pose = PixelPose.wave,
    this.size = 96,
    this.semanticLabel,
  });

  @override
  State<PixelMascot> createState() => _PixelMascotState();
}

class _PixelMascotState extends State<PixelMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: AppMotion.ambientFast,
  );

  bool _looping = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A loop that runs under "remove animations" is the thing that setting
    // exists to stop. Pixel still renders — held on the final frame — so the
    // screen is not suddenly empty.
    final shouldLoop = AppMotion.loopsEnabled(context);
    if (shouldLoop == _looping) return;
    _looping = shouldLoop;
    if (shouldLoop) {
      _loop.repeat(reverse: true);
    } else {
      _loop.stop();
      _loop.value = 1;
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final body = AnimatedBuilder(
      animation: CurvedAnimation(parent: _loop, curve: AppMotion.curveLoop),
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_loop.value);
        return Transform.translate(
          // ±6 px, the app's one ambient float, shared with the onboarding
          // artwork so the two drift at the same rate.
          offset: Offset(0, -AppMotion.floatOffset * t),
          child: Transform.rotate(
            angle: switch (widget.pose) {
              // Pixel nods while inspecting and tilts to look while pointing.
              PixelPose.inspect => 0.06 * t,
              PixelPose.point => -0.05 * t,
              PixelPose.wave => 0.03 * t,
            },
            child: child,
          ),
        );
      },
      child: _PixelBody(size: widget.size, pose: widget.pose),
    );

    final scene = SizedBox(
      height: widget.size * 1.35,
      width: widget.size * 1.5,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          body,
          if (widget.pose == PixelPose.inspect)
            Positioned(right: 0, top: 0, child: _Pop(loop: _loop)),
          if (widget.pose == PixelPose.point)
            Positioned(
              right: 0,
              bottom: widget.size * 0.22,
              child: _Pointer(loop: _loop, size: widget.size),
            ),
          if (widget.pose == PixelPose.wave)
            Positioned(
              left: 0,
              top: widget.size * 0.28,
              child: _Hand(loop: _loop, size: widget.size),
            ),
        ],
      ),
    );

    if (widget.semanticLabel == null) {
      return ExcludeSemantics(child: scene);
    }
    return Semantics(
      label: widget.semanticLabel,
      image: true,
      child: ExcludeSemantics(child: scene),
    );
  }
}

/// The phone itself: an ink body, a white screen, two eyes and a smile.
class _PixelBody extends StatelessWidget {
  final double size;
  final PixelPose pose;

  const _PixelBody({required this.size, required this.pose});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final width = size * 0.62;
    final eye = size * 0.085;

    // Where Pixel is looking. Inspecting means looking down at the phone it is
    // holding; pointing means looking off to the side at what it points at.
    final gaze = switch (pose) {
      PixelPose.inspect => const Offset(0, 0.25),
      PixelPose.point => const Offset(0.3, 0),
      PixelPose.wave => Offset.zero,
    };

    return Container(
      height: size,
      width: width,
      padding: EdgeInsets.all(size * 0.055),
      decoration: BoxDecoration(
        color: colors.illustrationInk,
        borderRadius: BorderRadius.circular(size * 0.2),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(size * 0.15),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 2; i++) ...[
                  if (i == 1) SizedBox(width: eye * 1.4),
                  Transform.translate(
                    offset: Offset(gaze.dx * eye, gaze.dy * eye),
                    child: Container(
                      height: eye,
                      width: eye,
                      decoration: BoxDecoration(
                        color: colors.illustrationInk,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            SizedBox(height: size * 0.06),
            // The smile: a half-round of ink, bronze-lined so Pixel carries the
            // brand's one accent.
            Container(
              height: size * 0.07,
              width: size * 0.2,
              decoration: BoxDecoration(
                color: colors.accent,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(size * 0.07),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The tick that pops beside Pixel while it inspects.
class _Pop extends StatelessWidget {
  final Animation<double> loop;
  const _Pop({required this.loop});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ScaleTransition(
      scale: CurvedAnimation(parent: loop, curve: AppMotion.curvePop),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.s4 + 2),
        decoration: BoxDecoration(color: colors.accent, shape: BoxShape.circle),
        child: Icon(
          Icons.check_rounded,
          size: AppSize.iconSm,
          color: colors.onActionPrimary,
        ),
      ),
    );
  }
}

/// The arm Pixel points with, aimed at whatever is below and to the right.
class _Pointer extends StatelessWidget {
  final Animation<double> loop;
  final double size;

  const _Pointer({required this.loop, required this.size});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedBuilder(
      animation: loop,
      builder: (context, child) => Transform.translate(
        offset: Offset(AppSpacing.s4 * loop.value, 0),
        child: child,
      ),
      child: Icon(
        Icons.arrow_forward_rounded,
        size: size * 0.26,
        color: colors.illustrationInk,
      ),
    );
  }
}

/// The waving hand.
class _Hand extends StatelessWidget {
  final Animation<double> loop;
  final double size;

  const _Hand({required this.loop, required this.size});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedBuilder(
      animation: loop,
      builder: (context, child) => Transform.rotate(
        angle: -0.4 + 0.5 * loop.value,
        alignment: Alignment.bottomRight,
        child: child,
      ),
      child: Container(
        height: size * 0.12,
        width: size * 0.3,
        decoration: BoxDecoration(
          color: colors.illustrationInk,
          borderRadius: AppRadius.chipR,
        ),
      ),
    );
  }
}
