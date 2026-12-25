import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_button.dart';
import '../../common/widgets/animations/animated_page_indicator.dart';
import '../../core/colors/legacy_colors.dart';
import '../../core/motion.dart';
import 'onboarding_view_model.dart';
import 'widgets/onboarding_scene_page.dart';
import 'widgets/onboarding_scenes.dart';
import 'widgets/onboarding_top_bar.dart';

export 'widgets/onboarding_scenes.dart' show onboardingLayers;

/// Four animated onboarding scenes; completion is persisted via [OnboardingViewModel].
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
  // Local PageController retained strictly for swipe pagination & smooth dot interpolation.
  final _pager = PageController();

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await context.read<OnboardingViewModel>().completeOnboarding();
    if (mounted) widget.onDone();
  }

  void _next(bool isLast) {
    if (isLast) {
      _finish();
      return;
    }
    _pager.nextPage(duration: Motion.screen, curve: Motion.move);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.read<OnboardingViewModel>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: LegacyColors.background,
        body: SafeArea(
          child: Column(
            children: [
              Selector<OnboardingViewModel, bool>(
                selector: (_, m) => !m.isLast,
                builder: (_, showSkip, _) =>
                    OnboardingTopBar(onSkip: _finish, showSkip: showSkip),
              ),
              Expanded(
                child: Selector<OnboardingViewModel, int>(
                  selector: (_, m) => m.currentIndex,
                  builder: (_, currentIndex, _) => PageView.builder(
                    controller: _pager,
                    itemCount: onboardingScenes.length,
                    onPageChanged: vm.setCurrentIndex,
                    itemBuilder: (context, i) => OnboardingScenePage(
                      scene: onboardingScenes[i],
                      playKey: currentIndex == i ? '$i-visible' : '$i-idle',
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: Column(
                  children: [
                    AnimatedBuilder(
                      animation: _pager,
                      builder: (_, _) => AnimatedPageIndicator(
                        count: onboardingScenes.length,
                        page: _pager.hasClients ? (_pager.page ?? 0) : 0,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Selector<OnboardingViewModel, bool>(
                      selector: (_, m) => m.isLast,
                      builder: (_, isLast, _) => BrandButton(
                        label: isLast ? 'Get started' : 'Next',
                        onPressed: () => _next(isLast),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
