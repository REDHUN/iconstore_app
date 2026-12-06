import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/staff_repository.dart';

/// Loads a staff repair assignment and runs workflow transitions, IMEI, and note updates.
class StaffRepairViewModel extends ChangeNotifier {
  final int id;
  final StaffRepository _repository;

  bool _loading = true;
  bool _busy = false;
  Object? _error;
  Map<String, dynamic>? _booking;
  bool _disposed = false;

  StaffRepairViewModel({required this.id, StaffRepository? repository})
    : _repository = repository ?? resolve<StaffRepository>();

  bool get loading => _loading;
  bool get busy => _busy;
  Object? get error => _error;
  Map<String, dynamic>? get booking => _booking;

  (String action, String label)? get nextStep => switch (_booking?['state']) {
    'booked' => ('confirm', 'Confirm booking'),
    'confirmed' => ('start', 'Start repair'),
    'in_progress' => ('ready', 'Mark ready'),
    'ready' => ('done', 'Deliver to customer'),
    _ => null,
  };

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _repository.fetchRepairJob(id);
      if (_disposed) return;
      _booking = data;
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

  Future<Object?> runAction(String action, Map<String, dynamic> body) async {
    _busy = true;
    notifyListeners();
    try {
      await _repository.repairAction(id, action, body);
      await load();
      return null;
    } catch (e) {
      return e;
    } finally {
      if (!_disposed) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
