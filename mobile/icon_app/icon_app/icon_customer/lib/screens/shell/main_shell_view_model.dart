import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/shop_repository.dart';
import '../../state/market_state.dart';

/// Top-level bottom bar destinations of [MainShell].
///
/// The first three keep the service ids 0/1/2 that [ShopRepository] persists,
/// so the launcher still reopens on the service the user left.
enum ShellTab { store, market, repair, sell, account }

/// Coordinates startup loading flags and splash completion handoff for the app launcher.
class LauncherViewModel extends ChangeNotifier {
  final ShopRepository _shopRepository;
  final MarketState _marketState;

  bool? _onboarded;
  int _initialService = 0;
  bool _splashPlayed = false;
  bool _disposed = false;

  LauncherViewModel(this._marketState, {ShopRepository? shopRepository})
    : _shopRepository = shopRepository ?? resolve<ShopRepository>();

  bool? get onboarded => _onboarded;
  int get initialService => _initialService;
  bool get splashPlayed => _splashPlayed;

  Future<void> init() async {
    final results = await Future.wait([
      _shopRepository.isOnboardingComplete(),
      _shopRepository.getActiveService(),
    ]);
    if (_disposed) return;
    _onboarded = results[0] as bool;
    _initialService = results[1] as int;
    notifyListeners();
    unawaited(_locateOnce());
  }

  Future<void> _locateOnce() async {
    await _marketState.init();
    if (_disposed || _marketState.hasPlace) return;
    await _marketState.useCurrentLocation();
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

/// Manages the active destination of [MainShell]'s single bottom bar.
class MainShellViewModel extends ChangeNotifier {
  final ShopRepository _shopRepository;

  ShellTab _tab;

  MainShellViewModel({int initialService = 0, ShopRepository? shopRepository})
    : _tab = ShellTab.values[initialService.clamp(0, 2)],
      _shopRepository = shopRepository ?? resolve<ShopRepository>();

  ShellTab get tab => _tab;
  int get tabIndex => _tab.index;

  void setTab(int index) {
    final next = ShellTab.values[index.clamp(0, ShellTab.values.length - 1)];
    if (next == _tab) return;
    _tab = next;
    notifyListeners();
    // Store, Market and Repair are still services 0, 1 and 2 on disk, so what
    // the launcher reopens on is unchanged. Sell and Account are not services
    // and deliberately do not overwrite that choice.
    if (next.index <= 2) _shopRepository.setActiveService(next.index);
  }

  /// Open one of the three services: 0 = Store, 1 = Market, 2 = Repair.
  void setSection(int index) => setTab(index.clamp(0, 2));
}
