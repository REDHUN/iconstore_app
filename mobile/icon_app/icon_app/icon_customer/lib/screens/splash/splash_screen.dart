import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/colors/legacy_colors.dart';
import '../../core/motion.dart';
import 'splash_view_model.dart';
import 'widgets/splash_mark.dart';
import 'widgets/splash_wait_bar.dart';

/// The splash artwork: the animated wordmark.
const splashMarkAsset = 'assets/gif/splash_screen.gif';

/// The ground the splash paints, sampled from [splashMarkAsset].
const splashGround = LegacyColors.splashBackground;

/// How long one pass of [splashMarkAsset] takes: 12 frames at 150 ms.
const splashLoopDuration = Duration(milliseconds: 1800);

/// The iCON splash: the animated wordmark on the brand ground.
class SplashScreen extends StatelessWidget {
  /// Called once the sequence has played. The caller decides what comes next.
  final VoidCallback? onFinished;

  /// When false the splash keeps playing: startup is still running.
  final bool ready;

  const SplashScreen({super.key, this.onFinished, this.ready = true});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) =>
          SplashViewModel(ready, onFinished, loopDuration: splashLoopDuration),
      child: _SplashView(ready: ready, onFinished: onFinished),
    );
  }
}

class _SplashView extends StatefulWidget {
  final bool ready;
  final VoidCallback? onFinished;

  const _SplashView({required this.ready, required this.onFinished});

  @override
  State<_SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<_SplashView>
    with SingleTickerProviderStateMixin {
  // Local AnimationController retained strictly for the entrance fade-in visual.
  //
  // Built in initState, not lazily. Under reduced motion `build` takes the
  // AlwaysStoppedAnimation branch and never reads this field, so a `late final`
  // initialiser was first evaluated inside dispose() — where the ticker's
  // ancestor lookup throws "Looking up a deactivated widget's ancestor is
  // unsafe" and the app dies on the way out of the splash. A lazy controller in
  // a widget whose build can skip it is always this bug.
  late final AnimationController _in;

  @override
  void initState() {
    super.initState();
    _in = AnimationController(vsync: this, duration: Motion.card)..forward();
  }

  @override
  void didUpdateWidget(covariant _SplashView oldWidget) {
    super.didUpdateWidget(oldWidget);
    context.read<SplashViewModel>().update(
      ready: widget.ready,
      onFinished: widget.onFinished,
    );
  }

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = reducedMotion(context);
    final width = (MediaQuery.sizeOf(context).shortestSide * 0.64).clamp(
      180.0,
      300.0,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: splashGround,
        body: Stack(
          children: [
            Center(
              child: FadeTransition(
                opacity: still ? const AlwaysStoppedAnimation(1.0) : _in,
                child: SplashMark(
                  assetPath: splashMarkAsset,
                  width: width,
                  still: still,
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 64,
              child: Center(
                child: Selector<SplashViewModel, bool>(
                  selector: (_, vm) => vm.isSlow,
                  builder: (_, isSlow, _) =>
                      SplashWaitBar(visible: isSlow, still: still),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
