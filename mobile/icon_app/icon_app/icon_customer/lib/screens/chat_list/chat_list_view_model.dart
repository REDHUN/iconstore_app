import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/market_repository.dart';
import '../../state/auth_state.dart';
import '../../state/market_state.dart';

/// Loads marketplace chat threads, polls periodically for new messages, and syncs unread count.
class ChatListViewModel extends ChangeNotifier {
  final AuthState _auth;
  final MarketState _market;
  final MarketRepository _repository;

  List<dynamic>? _items;
  Object? _error;
  Timer? _poll;
  bool _disposed = false;

  ChatListViewModel({
    required AuthState authState,
    required MarketState marketState,
    MarketRepository? repository,
  }) : _auth = authState,
       _market = marketState,
       _repository = repository ?? resolve<MarketRepository>() {
    _auth.addListener(_onAuthChanged);
  }

  List<dynamic>? get items => _items;
  Object? get error => _error;
  bool get loggedIn => _auth.loggedIn;

  void start() {
    load();
    _poll = Timer.periodic(
      const Duration(seconds: 15),
      (_) => load(silent: true),
    );
  }

  void _onAuthChanged() {
    if (_disposed) return;
    load();
  }

  Future<void> load({bool silent = false}) async {
    if (!_auth.loggedIn) {
      if (_disposed) return;
      _items = const [];
      _error = null;
      notifyListeners();
      return;
    }
    try {
      final data = await _repository.fetchThreads();
      if (_disposed) return;
      _market.setUnread(data['unread'] as int? ?? 0);
      _items = data['items'] as List;
      _error = null;
      notifyListeners();
    } catch (e) {
      if (!_disposed && !silent) {
        _error = e;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _auth.removeListener(_onAuthChanged);
    _poll?.cancel();
    super.dispose();
  }
}
