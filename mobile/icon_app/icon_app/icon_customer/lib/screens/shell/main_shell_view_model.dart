import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/shop_repository.dart';
import '../../services/push_notification_service.dart';
import '../../state/market_state.dart';

/// Which navigation layout the shell draws. The user picks this in Account;
/// it is stored by [ShopRepository] and survives a restart.
enum NavStyle {
  /// One bottom bar, always present: Store, Market, Repair, Sell, Account.
  oneBar,

  /// The original: a Home/Search/Profile bar, a segmented service switcher
  /// above Store, Marketplace and Repair, and a five-slot bar of the
  /// marketplace's own that replaces the shell's while Market is open.
  classic,
}

/// Destinations of the one-bar layout.
///
/// The first three keep the service ids 0/1/2 that [ShopRepository] persists,
/// so the launcher still reopens on the service the user left, and so the
/// two layouts agree about which service is current.
enum ShellTab { store, market, repair, sell, account }

/// Destinations of the classic layout's own bar.
enum ClassicTab { browse, search, profile }

/// Coordinates startup loading flags and splash completion handoff for the app launcher.
class LauncherViewModel extends ChangeNotifier {
  final ShopRepository _shopRepository;
  final MarketState _marketState;

  bool? _onboarded;
  int _initialService = 0;
  NavStyle _navStyle = NavStyle.oneBar;
  bool _splashPlayed = false;
  bool _disposed = false;

  LauncherViewModel(this._marketState, {ShopRepository? shopRepository})
    : _shopRepository = shopRepository ?? resolve<ShopRepository>();

  bool? get onboarded => _onboarded;
  int get initialService => _initialService;
  NavStyle get navStyle => _navStyle;
  bool get splashPlayed => _splashPlayed;

  Future<void> init() async {
    final results = await Future.wait([
      _shopRepository.isOnboardingComplete(),
      _shopRepository.getActiveService(),
      _shopRepository.getNavStyle(),
    ]);
    if (_disposed) return;
    _onboarded = results[0] as bool;
    _initialService = results[1] as int;
    _navStyle = (results[2] as int) == 1 ? NavStyle.classic : NavStyle.oneBar;
    notifyListeners();
    unawaited(_locateOnce());
  }

  Future<void> _locateOnce() async {
    await _marketState.init();
    if (_disposed || _marketState.hasPlace) return;
    await _marketState.useCurrentLocation(prompt: false);
  }

  void markSplashPlayed() {
    if (_splashPlayed) return;
    _splashPlayed = true;
    notifyListeners();
  }

  void markOnboarded() {
    _onboarded = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Manages the active destination of [MainShell], in either layout.
class MainShellViewModel extends ChangeNotifier {
  final ShopRepository _shopRepository;
  final MarketState? marketState;
  final PushNotificationService? pushService;

  NavStyle _style;
  ShellTab _tab;
  ClassicTab _classicTab = ClassicTab.browse;
  bool _marketLocationPrompted = false;

  MainShellViewModel({
    int initialService = 0,
    NavStyle initialStyle = NavStyle.oneBar,
    ShopRepository? shopRepository,
    this.marketState,
    this.pushService,
  }) : _tab = ShellTab.values[initialService.clamp(0, 2)],
       _style = initialStyle,
       _shopRepository = shopRepository ?? resolve<ShopRepository>() {
    if (pushService != null || marketState != null) {
      unawaited(_requestHomePermissions());
    }
  }

  Future<void> _requestHomePermissions() async {
    await pushService?.requestPermission();
    await _ensureMarketLocation();
  }

  NavStyle get style => _style;
  ShellTab get tab => _tab;
  int get tabIndex => _tab.index;

  // ── Classic layout ────────────────────────────────────────────────────────

  ClassicTab get classicTab => _classicTab;
  int get classicTabIndex => _classicTab.index;

  /// Which of the three services is current. Shared with [tab] so that
  /// switching layout keeps the user where they were.
  int get section => _tab.index <= 2 ? _tab.index : 0;

  /// Store embeds its own switcher; the other two services get one above them.
  bool get storeMode => section == 0;

  /// Repair hides the classic bar, and Marketplace brings its own.
  bool get showClassicNav => _classicTab != ClassicTab.browse || section == 0;

  void setClassicTab(int index) {
    final next =
        ClassicTab.values[index.clamp(0, ClassicTab.values.length - 1)];
    if (next == _classicTab) return;
    _classicTab = next;
    notifyListeners();
  }

  // ── Shared ────────────────────────────────────────────────────────────────

  void setTab(int index) {
    final next = ShellTab.values[index.clamp(0, ShellTab.values.length - 1)];
    if (next == _tab) return;
    _tab = next;
    notifyListeners();
    // Store, Market and Repair are still services 0, 1 and 2 on disk, so what
    // the launcher reopens on is unchanged. Sell and Account are not services
    // and deliberately do not overwrite that choice.
    if (next.index <= 2) _shopRepository.setActiveService(next.index);
    if (next == ShellTab.market) {
      unawaited(_ensureMarketLocation());
    }
  }

  Future<void> _ensureMarketLocation() async {
    final market = marketState;
    if (market == null || _marketLocationPrompted) return;
    _marketLocationPrompted = true;
    await market.init();
    if (!market.hasPlace) {
      await market.useCurrentLocation();
    }
  }

  /// Open one of the three services: 0 = Store, 1 = Market, 2 = Repair.
  void setSection(int index) {
    final clamped = index.clamp(0, 2);
    if (_style == NavStyle.classic) _classicTab = ClassicTab.browse;
    setTab(clamped);
  }

  Future<void> setStyle(NavStyle style) async {
    if (style == _style) return;
    _style = style;
    // Sell and Account have no home in the classic layout, so fall back to
    // the service the user was last on rather than stranding them.
    if (style == NavStyle.classic) {
      _classicTab = ClassicTab.browse;
      if (_tab.index > 2) _tab = ShellTab.values[section];
    }
    notifyListeners();
    await _shopRepository.setNavStyle(style == NavStyle.classic ? 1 : 0);
  }
}
