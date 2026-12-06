import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/account_repository.dart';

/// Holds Account screen server URL state and delegates persistence to [AccountRepository].
class AccountViewModel extends ChangeNotifier {
  final AccountRepository _repository;

  AccountViewModel({AccountRepository? repository})
    : _repository = repository ?? resolve<AccountRepository>();

  String get serverBaseUrl => _repository.serverBaseUrl;

  Future<void> updateServerBaseUrl(String url) async {
    await _repository.updateServerBaseUrl(url);
    notifyListeners();
  }
}
