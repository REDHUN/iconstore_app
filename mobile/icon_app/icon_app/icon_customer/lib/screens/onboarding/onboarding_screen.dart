import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_page_indicator.dart';
import '../../theme/theme.dart';
import '../../ui/components/app_buttons.dart';
import 'onboarding_view_model.dart';
import 'widgets/onboarding_ground.dart';
import 'widgets/onboarding_layout.dart';
import 'widgets/onboarding_picture.dart';
import 'widgets/onboarding_scene_page.dart';
import 'widgets/onboarding_scenes.dart';
import 'widgets/onboarding_top_bar.dart';

/// Four welcome pages; completion is persisted via [OnboardingViewModel].
class OnboardingScreen extends StatelessWidget {
  /// Called when the user finishes or skips. The caller routes onwards.
  final VoidCallback onDone;

  const OnboardingScreen({super.key, required this.onDone});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => OnboardingViewModel(totalScenes: onboardingScenes.length),
      child: _OnboardingView(onDone: onDone),
    );
  }
}

class _OnboardingView extends StatefulWidget {
  final VoidCallback onDone;

  const _OnboardingView({required this.onDone});

  @override
  State<_OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<_OnboardingView> {
  // Local PageController retained strictly for swipe pagination & smooth
  // interpolation of the pictures, the words and the dots.
  final _pager = PageController();
  late final AppLifecycleListener _app;

  /// False while the app is in the background, where nothing floats.
  bool _awake = true;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _app = AppLifecycleListener(
      onShow: () => setState(() => _awake = true),
      onHide: () => setState(() => _awake = false),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _prepareNext(context.read<OnboardingViewModel>().currentIndex);
  }

  @override
  void dispose() {
    _app.dispose();
    _pager.dispose();
    super.dispose();
  }

  void _prepareNext(int page) =>
      unawaited(OnboardingPicture.prepare(context, page + 1));

  /// Where the pager is, 1.4 on the way from the second page to the third. It
  /// cannot be asked before it has been laid out.
  double get _page => _pager.hasClients && _pager.position.hasContentDimensions
      ? _pager.page!
      : context.read<OnboardingViewModel>().currentIndex.toDouble();

  Future<void> _finish() async {
    // Two quick taps are one.
    if (_finishing) return;
    _finishing = true;
    HapticFeedback.lightImpact();
    await context.read<OnboardingViewModel>().completeOnboarding();
    if (mounted) widget.onDone();
  }

  void _next(bool isLast) {
    if (isLast) {
      _finish();
      return;
    }
    HapticFeedback.lightImpact();
    if (AppMotion.reduced(context)) {
      _pager.jumpToPage(_page.round() + 1);
    } else {
      _pager.nextPage(duration: AppWelcome.turn, curve: AppWelcome.turnCurve);
    }
  }

  void _opened(int page) {
    context.read<OnboardingViewModel>().setCurrentIndex(page);
    _prepareNext(page);
  }

  @override
  Widget build(BuildContext context) {
    final still = AppMotion.reduced(context);
    final layout = OnboardingLayout.of(context);
    final at = layout.at;
    final count = onboardingScenes.length;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: AppPalette.transparent,
        systemNavigationBarColor: AppWelcome.panel,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppWelcome.groundFoot,
        // A screen reader comes to these in the order of the sort keys: the
        // page, which page it is, and then the buttons.
        body: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(child: OnboardingGround(at: at)),
            ),
            Positioned.fill(
              child: Semantics(
                sortKey: const OrdinalSortKey(1),
                container: true,
                explicitChildNodes: true,
                child: ScrollConfiguration(
                  // Pulling past the first or the last page would stretch the
                  // people on Android.
                  behavior: ScrollConfiguration.of(
                    context,
                  ).copyWith(overscroll: false),
                  child: Selector<OnboardingViewModel, int>(
                    selector: (_, m) => m.currentIndex,
                    builder: (_, open, _) => PageView.builder(
                      controller: _pager,
                      itemCount: count,
                      onPageChanged: _opened,
                      itemBuilder: (_, i) => OnboardingScenePage(
                        index: i,
                        layout: layout,
                        pager: _pager,
                        away: () => i - _page,
                        playing: _awake && i == open,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fromRect(
              rect: at.bar,
              child: Selector<OnboardingViewModel, bool>(
                selector: (_, m) => !m.isLast,
                builder: (_, showSkip, _) => OnboardingTopBar(
                  onSkip: _finish,
                  showSkip: showSkip,
                  logoOrder: 0,
                  skipOrder: 4,
                ),
              ),
            ),
            Positioned(
              left: at.dots.dx - AppWelcome.dotGap / 2,
              top: at.dots.dy - AppWelcome.dotSize / 2,
              child: Selector<OnboardingViewModel, int>(
                selector: (_, m) => m.currentIndex,
                builder: (_, open, child) => Semantics(
                  sortKey: const OrdinalSortKey(2),
                  container: true,
                  // Said aloud when Next is pressed: the button keeps the focus
                  // and would otherwise change nothing that can be heard.
                  liveRegion: true,
                  label: 'Page ${open + 1} of $count',
                  child: child,
                ),
                child: ExcludeSemantics(
                  child: AnimatedBuilder(
                    animation: _pager,
                    builder: (_, _) => AnimatedPageIndicator(
                      count: count,
                      page: still ? _page.roundToDouble() : _page,
                      active: AppWelcome.dotOpen,
                      inactive: AppWelcome.dot,
                      compact: true,
                      size: AppWelcome.dotSize,
                      length: AppWelcome.dotLength,
                      gap: AppWelcome.dotGap,
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fromRect(
              rect: at.button,
              child: Semantics(
                sortKey: const OrdinalSortKey(3),
                child: Selector<OnboardingViewModel, bool>(
                  selector: (_, m) => m.isLast,
                  builder: (_, isLast, _) => PrimaryButton(
                    label: isLast ? 'Get started' : 'Next',
                    height: AppWelcome.buttonHeight,
                    radius: AppWelcome.buttonRadius,
                    color: AppWelcome.ink,
                    labelStyle: AppWelcome.button(context.text),
                    onPressed: () => _next(isLast),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
