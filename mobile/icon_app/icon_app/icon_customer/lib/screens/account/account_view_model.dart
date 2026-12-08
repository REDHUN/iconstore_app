import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/account_repository.dart';
import '../../repositories/shop_repository.dart';
import '../shell/main_shell_view_model.dart';

/// Holds Account screen server URL state and delegates persistence to [AccountRepository].
class AccountViewModel extends ChangeNotifier {
  final AccountRepository _repository;
  final ShopRepository _shopRepository;

  NavStyle _navStyle = NavStyle.oneBar;

  AccountViewModel({
    AccountRepository? repository,
    ShopRepository? shopRepository,
  }) : _repository = repository ?? resolve<AccountRepository>(),
       _shopRepository = shopRepository ?? resolve<ShopRepository>();

  String get serverBaseUrl => _repository.serverBaseUrl;

  /// Which navigation layout is set. Read from disk rather than from the
  /// shell, because Account is also reachable as a pushed route, where no
  /// shell view model is above us.
  NavStyle get navStyle => _navStyle;

  Future<void> loadNavStyle() async {
    _navStyle = await _shopRepository.getNavStyle() == 1
        ? NavStyle.classic
        : NavStyle.oneBar;
    notifyListeners();
  }

  Future<void> setNavStyle(NavStyle style) async {
    if (style == _navStyle) return;
    _navStyle = style;
    notifyListeners();
    await _shopRepository.setNavStyle(style == NavStyle.classic ? 1 : 0);
  }

  Future<void> updateServerBaseUrl(String url) async {
    await _repository.updateServerBaseUrl(url);
    notifyListeners();
  }
}
