import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/shop_repository.dart';

/// State and persistence handler for the onboarding pager flow.
class OnboardingViewModel extends ChangeNotifier {
  final ShopRepository _shopRepository;
  final int totalScenes;

  int _currentIndex = 0;

  OnboardingViewModel({
    required this.totalScenes,
    ShopRepository? shopRepository,
  }) : _shopRepository = shopRepository ?? resolve<ShopRepository>();

  int get currentIndex => _currentIndex;
  bool get isLast => _currentIndex >= totalScenes - 1;

  void setCurrentIndex(int index) {
    if (index == _currentIndex) return;
    _currentIndex = index;
    notifyListeners();
  }

  /// Marks onboarding complete in persistent storage.
  Future<void> completeOnboarding() async {
    await _shopRepository.markOnboardingComplete();
  }
}
