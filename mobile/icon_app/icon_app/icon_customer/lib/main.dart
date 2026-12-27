import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/app_prefs.dart';
import 'core/di/service_locator.dart';
import 'theme/theme.dart';
import 'screens/chat_thread/chat_thread_screen.dart';
import 'screens/jobs/jobs_screen.dart';
import 'screens/notifications/notifications_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/order_detail/order_detail_screen.dart';
import 'screens/product_details/product_details_screen.dart';
import 'screens/repair_detail/repair_detail_screen.dart';
import 'screens/sell_request_detail/sell_request_detail_screen.dart';
import 'screens/shell/main_shell_screen.dart';
import 'screens/shell/main_shell_view_model.dart';
import 'screens/splash/splash_screen.dart';
import 'services/push_notification_service.dart';
import 'state/auth_state.dart';
import 'state/cart_state.dart';
import 'state/market_state.dart';
import 'state/store_theme.dart';

export 'screens/shell/main_shell_screen.dart' show MainShell;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  setupDependencies();
  // Not awaited: it only clears a key this version stopped writing, and
  // nothing on screen waits on it.
  unawaited(AppPrefs.dropRetiredKeys());
  await resolve<PushNotificationService>().initialize();
  // The system bars take their colours from the palette too, so a re-brand
  // reaches the very edges of the screen.
  const palette = AppPalette.midnightNavyTangerineLight;
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: AppPalette.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: palette.surface,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarDividerColor: palette.borderHairline,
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
      'sale.order' when resId != null => OrderDetail(id: resId),
      'icon.buyback.order' when resId != null => SellRequestDetail(id: resId),
      'icon.repair.booking' when resId != null => RepairDetail(id: resId),
      'icon.marketplace.thread' when resId != null => ChatThreadScreen(
        threadId: resId,
      ),
      // "Back in stock": the id is the phone, not the variant.
      'product.template' when resId != null => ProductScreen(productId: resId),
      _ => const NotificationsScreen(),
    };
    _navigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    // [AppThemeScope] holds the live palette: the colours the shop has switched
    // on in Odoo, or else Midnight navy & tangerine. In a debug build it can be
    // cycled, which is how we check that no screen has grown a colour of its
    // own.
    return AppThemeScope(
      chosen: resolve<StoreTheme>(),
      builder: (context, theme) => MaterialApp(
        navigatorKey: _navigatorKey,
        scaffoldMessengerKey: _messengerKey,
        title: 'iCON',
        debugShowCheckedModeBanner: false,
        theme: theme,
        themeMode: ThemeMode.light,
        home: ChangeNotifierProvider(
          create: (_) => LauncherViewModel()..init(),
          child: const _LauncherView(),
        ),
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
      duration: AppMotion.of(context, AppMotion.screen),
      switchInCurve: AppMotion.curve,
      switchOutCurve: AppMotion.curve,
      child: KeyedSubtree(key: ValueKey(screen.runtimeType), child: screen),
    );
  }
}
