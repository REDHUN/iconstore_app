import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/di/service_locator.dart';
import 'core/motion.dart';
import 'core/theme.dart';
import 'screens/jobs/jobs_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/shell/main_shell_screen.dart';
import 'screens/shell/main_shell_view_model.dart';
import 'screens/splash/splash_screen.dart';
import 'state/auth_state.dart';
import 'state/cart_state.dart';
import 'state/market_state.dart';

export 'screens/shell/main_shell_screen.dart' show MainShell;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  setupDependencies();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: AppColors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarDividerColor: AppColors.border,
    ),
  );
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthState()..init()),
        ChangeNotifierProvider(create: (_) => CartState()),
        ChangeNotifierProvider(create: (_) => MarketState()..init()),
      ],
      child: const IconApp(),
    ),
  );
}

class IconApp extends StatelessWidget {
  const IconApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'iCON',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: ThemeMode.light,
      home: ChangeNotifierProvider(
        create: (c) => LauncherViewModel(c.read<MarketState>())..init(),
        child: const _LauncherView(),
      ),
    );
  }
}

class _LauncherView extends StatelessWidget {
  const _LauncherView();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final vm = context.watch<LauncherViewModel>();
    final loaded = auth.ready && vm.onboarded != null;

    final Widget screen;
    if (!vm.splashPlayed || !loaded) {
      screen = SplashScreen(ready: loaded, onFinished: vm.markSplashPlayed);
    } else if (vm.onboarded == false) {
      screen = OnboardingScreen(onDone: vm.markOnboarded);
    } else {
      screen = auth.isStaff
          ? const JobsScreen()
          : MainShell(initialService: vm.initialService, style: vm.navStyle);
    }

    return AnimatedSwitcher(
      duration: motionOf(context, Motion.screen),
      switchInCurve: Motion.enter,
      switchOutCurve: Motion.enter,
      child: KeyedSubtree(key: ValueKey(screen.runtimeType), child: screen),
    );
  }
}
