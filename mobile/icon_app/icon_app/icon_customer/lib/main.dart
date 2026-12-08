import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/di/service_locator.dart';
import 'core/motion.dart';
import 'core/theme.dart';
import 'screens/chat_thread/chat_thread_screen.dart';
import 'screens/jobs/jobs_screen.dart';
import 'screens/notifications/notifications_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/repair_detail/repair_detail_screen.dart';
import 'screens/sell_request_detail/sell_request_detail_screen.dart';
import 'screens/shell/main_shell_screen.dart';
import 'screens/shell/main_shell_view_model.dart';
import 'screens/splash/splash_screen.dart';
import 'services/push_notification_service.dart';
import 'state/auth_state.dart';
import 'state/cart_state.dart';
import 'state/market_state.dart';

export 'screens/shell/main_shell_screen.dart' show MainShell;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  setupDependencies();
  await resolve<PushNotificationService>().initialize();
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

class IconApp extends StatefulWidget {
  const IconApp({super.key});

  @override
  State<IconApp> createState() => _IconAppState();
}

class _IconAppState extends State<IconApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  StreamSubscription<RemoteMessage>? _fgSub;
  StreamSubscription<RemoteMessage>? _tapSub;

  @override
  void initState() {
    super.initState();
    final push = resolve<PushNotificationService>();
    _fgSub = push.onForegroundMessage.listen(_handleForegroundMessage);
    _tapSub = push.onNotificationTap.listen(
      (msg) => _openNotificationTarget(msg.data),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final initial = push.consumeInitialMessage();
      if (initial != null) {
        _openNotificationTarget(initial.data);
      }
    });
  }

  @override
  void dispose() {
    _fgSub?.cancel();
    _tapSub?.cancel();
    super.dispose();
  }

  void _handleForegroundMessage(RemoteMessage message) {
    final title = message.notification?.title ?? '';
    final body = message.notification?.body ?? '';
    final text = [title, body].where((s) => s.isNotEmpty).join(' — ');
    if (text.isEmpty) return;

    _messengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis),
        action: SnackBarAction(
          label: 'View',
          onPressed: () => _openNotificationTarget(message.data),
        ),
      ),
    );
  }

  void _openNotificationTarget(Map<String, dynamic> data) {
    final resModel = data['res_model']?.toString();
    final resId = int.tryParse('${data['res_id'] ?? ''}');
    final Widget page = switch (resModel) {
      'icon.buyback.order' when resId != null => SellRequestDetail(id: resId),
      'icon.repair.booking' when resId != null => RepairDetail(id: resId),
      'icon.marketplace.thread' when resId != null => ChatThreadScreen(
        threadId: resId,
      ),
      _ => const NotificationsScreen(),
    };
    _navigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _messengerKey,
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
