import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/shop_repository.dart';
import '../../state/market_state.dart';

/// Top-level bottom bar destinations of [MainShell].
enum ShellTab { browse, search, profile }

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

/// Manages active bottom tab and active browse service state in [MainShell].
class MainShellViewModel extends ChangeNotifier {
  final ShopRepository _shopRepository;

  ShellTab _tab = ShellTab.browse;
  int _section;

  MainShellViewModel({int initialService = 0, ShopRepository? shopRepository})
    : _section = initialService.clamp(0, 2),
      _shopRepository = shopRepository ?? resolve<ShopRepository>();

  ShellTab get tab => _tab;
  int get tabIndex => _tab.index;
  int get section => _section;
  bool get storeMode => _section == 0;
  bool get showShellNav => _tab != ShellTab.browse || _section == 0;

  void setTab(int index) {
    final next = ShellTab.values[index.clamp(0, ShellTab.values.length - 1)];
    if (next == _tab) return;
    _tab = next;
    notifyListeners();
  }

  void setSection(int index) {
    final clamped = index.clamp(0, 2);
    if (clamped == _section) return;
    _section = clamped;
    notifyListeners();
    _shopRepository.setActiveService(clamped);
  }

  /// Backward-compatible mapping from old 5-tab indices onto the 3 services.
  /// Returns true if handled within the shell, false if AccountScreen must be pushed.
  bool goToLegacyTab(int index) {
    const map = [0, 0, 1, 2, -1];
    final target = index >= 0 && index < map.length ? map[index] : 0;
    if (target == -1) {
      setTab(ShellTab.profile.index);
      return true;
    }
    setTab(ShellTab.browse.index);
    setSection(target);
    return true;
  }
}
