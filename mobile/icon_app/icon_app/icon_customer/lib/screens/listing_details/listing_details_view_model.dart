import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/market_repository.dart';
import '../../state/market_state.dart';

/// Loads listing details and handles seller status changes, contact reveal, and abuse reporting.
class ListingDetailsViewModel extends ChangeNotifier {
  final int listingId;
  final MarketState _market;
  final MarketRepository _repository;

  Map<String, dynamic>? _listing;
  Object? _error;
  int _photoIndex = 0;
  bool _busy = false;
  bool _disposed = false;

  ListingDetailsViewModel({
    required this.listingId,
    required MarketState marketState,
    MarketRepository? repository,
  }) : _market = marketState,
       _repository = repository ?? resolve<MarketRepository>();

  Map<String, dynamic>? get listing => _listing;
  Object? get error => _error;
  int get photoIndex => _photoIndex;
  bool get busy => _busy;

  void setPhotoIndex(int index) {
    if (_photoIndex == index) return;
    _photoIndex = index;
    notifyListeners();
  }

  Future<void> load() async {
    try {
      final l = await _repository.fetchListingDetail(listingId);
      if (_disposed) return;
      _market.syncSaved([l]);
      _listing = l;
      _error = null;
      notifyListeners();
    } catch (e) {
      if (_disposed) return;
      _error = e;
      notifyListeners();
    }
  }

  Future<({String? phone, Object? error})> revealContactPhone() async {
    try {
      final data = await _repository.revealContact(listingId);
      return (phone: data['phone'] as String?, error: null);
    } catch (e) {
      return (phone: null, error: e);
    }
  }

  Future<({bool removed, bool success, Object? error})> updateStatus(
    String state,
  ) async {
    _busy = true;
    notifyListeners();
    try {
      final res = await _repository.updateListingStatus(listingId, state);
      if (_disposed) return (removed: false, success: true, error: null);
      if (state == 'removed') {
        return (removed: true, success: true, error: null);
      }
      _listing = res;
      notifyListeners();
      return (removed: false, success: true, error: null);
    } catch (e) {
      return (removed: false, success: false, error: e);
    } finally {
      if (!_disposed) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  Future<Object?> reportListing(String reason) async {
    try {
      await _repository.reportListing(listingId, reason);
      return null;
    } catch (e) {
      return e;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
