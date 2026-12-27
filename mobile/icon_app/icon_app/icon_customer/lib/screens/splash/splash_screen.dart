import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/app_prefs.dart';
import '../../theme/theme.dart';
import '../onboarding/widgets/onboarding_picture.dart';
import 'splash_view_model.dart';
import 'widgets/splash_mark.dart';
import 'widgets/splash_sky.dart';
import 'widgets/splash_wait_bar.dart';

/// The iCON Store splash: the logo draws itself under a pale blue sky.
class SplashScreen extends StatelessWidget {
  /// Called once the sequence has played. The caller decides what comes next.
  final VoidCallback? onFinished;

  /// When false the splash stays, with the logo at rest: startup is still
  /// running.
  final bool ready;

  const SplashScreen({super.key, this.onFinished, this.ready = true});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) =>
          SplashViewModel(ready, onFinished, loopDuration: AppSplash.play),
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
  /// The logo first, and the words up to the end.
  static final Duration _length = AppSplash.wordsFrom + AppSplash.wordsFade;

  // Built in initState, not lazily. Under reduced motion `build` never reads
  // this field, so a `late final` initialiser would first be evaluated inside
  // dispose() — where the ticker's ancestor lookup throws "Looking up a
  // deactivated widget's ancestor is unsafe" and the app dies on the way out of
  // the splash. A lazy controller in a widget whose build can skip it is always
  // this bug.
  late final AnimationController _clock;
  late final Animation<double> _logo;
  late final Animation<double> _words;

  @override
  void initState() {
    super.initState();
    _clock = AnimationController(vsync: this, duration: _length)..forward();
    _logo = _clock.drive(CurveTween(curve: Interval(0, _at(AppSplash.play))));
    _words = _clock.drive(
      CurveTween(
        curve: Interval(_at(AppSplash.wordsFrom), 1, curve: AppMotion.curve),
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepareWelcome());
  }

  /// Reads the pictures of the first welcome page while the logo plays, for
  /// somebody who will see it. Nothing waits for this.
  Future<void> _prepareWelcome() async {
    if (await AppPrefs.onboardingComplete() || !mounted) return;
    unawaited(OnboardingPicture.prepare(context, 0));
  }

  static double _at(Duration time) =>
      time.inMicroseconds / _length.inMicroseconds;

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
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = AppMotion.reduced(context);
    final words = AppSplash.words(context.text);
    final wordsHeight =
        MediaQuery.textScalerOf(context).scale(words.fontSize!) * words.height!;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final lineFoot = bottom + AppSplash.lineFoot(wordsHeight);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: AppPalette.transparent,
        systemNavigationBarColor: AppSplash.ground,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppSplash.ground,
        body: LayoutBuilder(
          builder: (context, box) {
            final screen = box.biggest;
            return Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: AppSplash.skyHeight(screen),
                  child: const SplashSky(),
                ),
                Positioned.fromRect(
                  rect: AppSplash.logo(
                    screen,
                    foot: lineFoot + AppSplash.line.height,
                  ),
                  child: SplashMark(progress: _logo, still: still),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: lineFoot,
                  child: Center(
                    child: Selector<SplashViewModel, bool>(
                      selector: (_, vm) => vm.isSlow,
                      builder: (_, isSlow, _) =>
                          SplashWaitBar(visible: isSlow, still: still),
                    ),
                  ),
                ),
                Positioned(
                  left: AppSpacing.page,
                  right: AppSpacing.page,
                  bottom: bottom + AppSplash.wordsFoot,
                  child: FadeTransition(
                    opacity: still ? const AlwaysStoppedAnimation(1.0) : _words,
                    // One line, also in the largest type on a narrow phone.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Buy · Sell · Repair', style: words),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
