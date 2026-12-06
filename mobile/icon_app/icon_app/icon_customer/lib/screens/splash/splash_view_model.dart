import 'dart:async';

import 'package:flutter/widgets.dart';

/// Manages timing and startup handoff state for the splash screen.
class SplashViewModel extends ChangeNotifier {
  static const Duration _patience = Duration(milliseconds: 700);

  final Duration loopDuration;
  VoidCallback? _onFinished;
  bool _ready;

  Timer? _loopTimer;
  Timer? _slowTimer;

  bool _played = false;
  bool _slow = false;
  bool _finished = false;
  bool _disposed = false;

  SplashViewModel(this._ready, this._onFinished, {required this.loopDuration}) {
    _startTimers();
  }

  /// Whether startup is taking longer than expected and the wait bar should appear.
  bool get isSlow => _slow;

  void _startTimers() {
    _loopTimer = Timer(loopDuration, () {
      _played = true;
      _maybeFinish();
    });
    _slowTimer = Timer(loopDuration + _patience, () {
      if (_disposed || _ready) return;
      _slow = true;
      notifyListeners();
    });
  }

  /// Syncs updated widget properties (e.g. startup readiness flipped to true).
  void update({required bool ready, VoidCallback? onFinished}) {
    _onFinished = onFinished;
    if (ready && !_ready) {
      _ready = true;
      _maybeFinish(deferred: true);
    } else {
      _ready = ready;
    }
  }

  void _maybeFinish({bool deferred = false}) {
    if (_disposed || !_played || !_ready || _finished) return;
    _finished = true;
    if (deferred) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) _onFinished?.call();
      });
    } else {
      _onFinished?.call();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _loopTimer?.cancel();
    _slowTimer?.cancel();
    super.dispose();
  }
}
