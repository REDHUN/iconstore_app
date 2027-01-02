import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'common/open_pages.dart';
import 'common/shop_news.dart';
import 'core/app_prefs.dart';
import 'core/di/service_locator.dart';
import 'theme/theme.dart';
import 'screens/jobs/jobs_screen.dart';
import 'screens/notifications/notifications_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/shell/main_shell_screen.dart';
import 'screens/shell/main_shell_view_model.dart';
import 'screens/splash/splash_screen.dart';
import 'services/push_notification_service.dart';
import 'state/auth_state.dart';
import 'state/cart_state.dart';
import 'state/market_state.dart';
import 'state/store_theme.dart';
import 'ui/components/app_feedback.dart';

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

  final _pages = OpenPages();

  StreamSubscription<RemoteMessage>? _newsSub;
  StreamSubscription<RemoteMessage>? _fgSub;
  StreamSubscription<RemoteMessage>? _tapSub;

  @override
  void initState() {
    super.initState();
    final push = resolve<PushNotificationService>();
    _newsSub = push.onMessageArrived.listen(
      (msg) => _pages.refresh(newsSubject(msg.data)),
    );
    _fgSub = push.onForegroundMessage.listen(_showNews);
    _tapSub = push.onNotificationTap.listen(
      (msg) => _openNews(newsSubject(msg.data)),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final initial = push.consumeInitialMessage();
      if (initial != null) {
        _openNews(newsSubject(initial.data));
      }
    });
  }

  @override
  void dispose() {
    _newsSub?.cancel();
    _fgSub?.cancel();
    _tapSub?.cancel();
    super.dispose();
  }

  void _showNews(RemoteMessage message) {
    final title = message.notification?.title ?? '';
    final text = message.notification?.body ?? '';
    final messenger = _messengerKey.currentState;
    if (messenger == null || (title.isEmpty && text.isEmpty)) return;

    final about = newsSubject(message.data);
    afterUndo(messenger, () {
      // Asked now and not when it came: the customer may have gone to the page
      // while the news waited.
      final here = _pages.isOnTop(about);
      // The new words are in the chat itself.
      if (here && about.model == NewsModel.chat) return;
      showAppMessage(
        messenger,
        kind: MessageKind.news,
        icon: newsGlyph(about),
        title: title,
        text: text,
        onView: here ? null : () => _openNews(about),
      );
    });
  }

  void _openNews(NewsSubject about) {
    _pages.refresh(about);
    if (_pages.isOnTop(about)) return;
    _navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => newsPage(about) ?? const NotificationsScreen(),
      ),
    );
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
        navigatorObservers: [_pages],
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
