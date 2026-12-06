import 'package:flutter/material.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/staff_repository.dart';

/// Holds inspection answers, IMEI entry, and workflow transitions for a pickup job.
class PickupViewModel extends ChangeNotifier {
  final int id;
  final StaffRepository _repository;

  final TextEditingController imeiController = TextEditingController();
  final Map<int, int> _single = {};
  final Set<int> _multi = {};

  Map<String, dynamic>? _order;
  bool _busy = false;
  bool _loading = true;
  Object? _error;
  bool _disposed = false;

  PickupViewModel({required this.id, StaffRepository? repository})
    : _repository = repository ?? resolve<StaffRepository>();

  Map<String, dynamic>? get order => _order;
  bool get busy => _busy;
  bool get loading => _loading;
  Object? get error => _error;
  Map<int, int> get singleAnswers => Map.unmodifiable(_single);
  Set<int> get multiAnswers => Set.unmodifiable(_multi);

  bool get editable =>
      _order?['state'] == 'new' || _order?['state'] == 'scheduled';

  Map<String, dynamic> get _inspectionBody => {
    'imei': imeiController.text.trim(),
    'option_ids': [..._single.values, ..._multi],
  };

  void _apply(Map<String, dynamic> o) {
    _order = o;
    if (imeiController.text.isEmpty && o['imei'] is String) {
      imeiController.text = o['imei'] as String;
    }
    final inspectionOpts = (o['inspection_option_ids'] as List?) ?? const [];
    final chosen = inspectionOpts.isNotEmpty
        ? inspectionOpts
        : ((o['option_ids'] as List?) ?? const []);
    _single.clear();
    _multi.clear();
    for (final q in ((o['questions'] as List?) ?? const [])) {
      for (final opt in ((q['options'] as List?) ?? const [])) {
        if (chosen.contains(opt['id'])) {
          if (q['type'] == 'single') {
            _single[q['id'] as int] = opt['id'] as int;
          } else {
            _multi.add(opt['id'] as int);
          }
        }
      }
    }
  }

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _repository.fetchPickup(id);
      if (_disposed) return;
      _apply(data);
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

  void toggleOption({
    required bool isSingle,
    required int questionId,
    required int optionId,
  }) {
    if (isSingle) {
      _single[questionId] = optionId;
    } else {
      if (!_multi.remove(optionId)) _multi.add(optionId);
    }
    notifyListeners();
  }

  Future<Object?> saveInspection() => runAction('inspection', _inspectionBody);

  Future<Object?> runAction(String action, [Map<String, dynamic>? body]) async {
    _busy = true;
    notifyListeners();
    try {
      final updated = await _repository.pickupAction(
        id,
        action,
        body ?? const {},
      );
      if (_disposed) return null;
      final questions = _order?['questions'];
      _apply({...updated, 'questions': questions});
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

  Future<Object?> saveAndConfirmInspection() async {
    _busy = true;
    notifyListeners();
    try {
      await _repository.saveInspection(id, _inspectionBody);
      final updated = await _repository.pickupAction(id, 'confirm');
      if (_disposed) return null;
      final questions = _order?['questions'];
      _apply({...updated, 'questions': questions});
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
    imeiController.dispose();
    super.dispose();
  }
}
