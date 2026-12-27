import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/market_repository.dart';
import '../../state/market_state.dart';

/// Manages chat thread loading, periodic polling, and sending messages.
class ChatThreadViewModel extends ChangeNotifier {
  final int? initialThreadId;
  final int? listingId;
  final Map<String, dynamic>? initialListing;
  final MarketState _market;
  final MarketRepository _repository;

  final TextEditingController inputController = TextEditingController();
  final ScrollController scrollController = ScrollController();

  Map<String, dynamic>? _thread;
  Object? _error;
  bool _sending = false;
  Timer? _poll;
  bool _disposed = false;

  ChatThreadViewModel({
    required MarketState marketState,
    this.initialThreadId,
    this.listingId,
    this.initialListing,
    MarketRepository? repository,
  }) : assert(initialThreadId != null || listingId != null),
       _market = marketState,
       _repository = repository ?? resolve<MarketRepository>();

  Map<String, dynamic>? get thread => _thread;
  Object? get error => _error;
  bool get sending => _sending;
  int? get threadId => _thread?['id'] as int? ?? initialThreadId;
  bool get isClosed => _thread?['is_closed'] == true;
  List<dynamic> get messages => (_thread?['messages'] as List?) ?? const [];
  String get role => '${_thread?['role'] ?? ''}';
  String get headerTitle =>
      _thread == null ? 'Chat' : '${_thread!['other_name']}';

  Map<String, dynamic>? get listing => _thread == null
      ? initialListing
      : Map<String, dynamic>.from(_thread!['listing'] as Map);

  void start() {
    open();
    _poll = Timer.periodic(const Duration(seconds: 8), (_) => refresh());
  }

  Future<void> open() async {
    try {
      final data = initialThreadId != null
          ? await _repository.fetchThread(initialThreadId!)
          : await _repository.openOrCreateThread(listingId!);
      if (_disposed) return;
      _thread = data;
      _error = null;
      notifyListeners();
      _afterMessages();
    } catch (e) {
      if (_disposed) return;
      _error = e;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    final id = threadId;
    if (id == null || _disposed) return;
    try {
      final next = await _repository.fetchThread(id);
      if (_disposed) return;
      final grew =
          (next['messages'] as List).length !=
          (_thread?['messages'] as List?)?.length;
      _thread = next;
      notifyListeners();
      if (grew) _afterMessages();
    } catch (_) {
      // Silent background poll failure; next tick retries.
    }
  }

  Future<Object?> sendMessage() =>
      sendQuickText(inputController.text, clearInput: true);

  Future<Object?> sendQuickText(String raw, {bool clearInput = false}) async {
    final body = raw.trim();
    final id = threadId;
    if (body.isEmpty || id == null || _sending) return null;
    _sending = true;
    notifyListeners();
    try {
      final next = await _repository.sendMessage(id, body);
      if (_disposed) return null;
      if (clearInput) inputController.clear();
      _thread = next;
      notifyListeners();
      _afterMessages();
      return null;
    } catch (e) {
      return e;
    } finally {
      if (!_disposed) {
        _sending = false;
        notifyListeners();
      }
    }
  }

  void _afterMessages() {
    _market.refreshUnread();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed || !scrollController.hasClients) return;
      // The list starts at its foot, with the newest message.
      scrollController.animateTo(
        scrollController.position.minScrollExtent,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _poll?.cancel();
    inputController.dispose();
    scrollController.dispose();
    super.dispose();
  }
}
