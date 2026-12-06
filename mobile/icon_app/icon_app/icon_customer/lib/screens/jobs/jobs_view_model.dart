import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../core/format.dart';
import '../../repositories/staff_repository.dart';

/// Loads and filters staff pickup & repair jobs by assignment scope and date.
class JobsViewModel extends ChangeNotifier {
  final StaffRepository _repository;

  String _scope = 'mine';
  bool _todayOnly = false;
  bool _loading = true;
  Object? _error;
  List<dynamic> _pickups = const [];
  List<dynamic> _repairs = const [];
  bool _disposed = false;

  JobsViewModel({StaffRepository? repository})
    : _repository = repository ?? resolve<StaffRepository>();

  String get scope => _scope;
  bool get todayOnly => _todayOnly;
  bool get loading => _loading;
  Object? get error => _error;
  List<dynamic> get pickups => _pickups;
  List<dynamic> get repairs => _repairs;
  String get serverBaseUrl => _repository.serverBaseUrl;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _repository.fetchJobs(
        scope: _scope,
        date: _todayOnly ? isoDate(DateTime.now()) : null,
      );
      if (_disposed) return;
      _pickups = (data['pickups'] as List?) ?? const [];
      _repairs = (data['repairs'] as List?) ?? const [];
    } catch (e) {
      if (_disposed) return;
      _error = e;
    } finally {
      if (!_disposed) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  void setScope(String value) {
    if (_scope == value) return;
    _scope = value;
    load();
  }

  void setTodayOnly(bool value) {
    if (_todayOnly == value) return;
    _todayOnly = value;
    load();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
