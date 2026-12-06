import 'package:flutter/material.dart';

import '../../core/di/service_locator.dart';
import '../../core/format.dart';
import '../../repositories/repair_repository.dart';
import '../../state/auth_state.dart';

/// Holds repair booking address/slot/store selection and submission logic.
class RepairBookingViewModel extends ChangeNotifier {
  final RepairRepository _repository;
  final Map<String, dynamic> model;
  final List<dynamic> prices;
  final List<dynamic> unpricedIssues;

  late final TextEditingController streetController;
  late final TextEditingController street2Controller;
  late final TextEditingController cityController;
  late final TextEditingController zipController;
  late final TextEditingController noteController;

  String _mode;
  String? _date = isoDate(DateTime.now().add(const Duration(days: 1)));
  String? _slot = '12_15';
  int? _storeId;
  bool _busy = false;
  bool _disposed = false;

  RepairBookingViewModel({
    required AuthState authState,
    required this.model,
    required this.prices,
    this.unpricedIssues = const [],
    String initialMode = 'doorstep',
    String initialNote = '',
    int? initialStoreId,
    RepairRepository? repository,
  }) : _mode = initialMode,
       _storeId = initialStoreId,
       _repository = repository ?? resolve<RepairRepository>() {
    noteController = TextEditingController(text: initialNote);
    final u = authState.user ?? {};
    String str(String key) => (u[key] is String) ? u[key] as String : '';
    streetController = TextEditingController(text: str('street'));
    street2Controller = TextEditingController(text: str('street2'));
    cityController = TextEditingController(text: str('city'));
    zipController = TextEditingController(text: str('zip'));
  }

  String get mode => _mode;
  String? get date => _date;
  String? get slot => _slot;
  int? get storeId => _storeId;
  bool get busy => _busy;

  num get total =>
      prices.fold<num>(0, (sum, p) => sum + ((p['price'] as num?) ?? 0));

  void setMode(String value) {
    if (_mode == value) return;
    _mode = value;
    notifyListeners();
  }

  void setDate(String? value) {
    _date = value;
    notifyListeners();
  }

  void setSlot(String? value) {
    _slot = value;
    notifyListeners();
  }

  void setStoreId(int? value) {
    _storeId = value;
    notifyListeners();
  }

  Future<
    ({Map<String, dynamic>? booking, String? validationError, Object? error})
  >
  submit({required bool formValid}) async {
    if (_mode != 'store' && !formValid) {
      return (booking: null, validationError: null, error: null);
    }
    if (_mode == 'store' && _storeId == null) {
      return (booking: null, validationError: 'Choose a store', error: null);
    }

    _busy = true;
    notifyListeners();
    try {
      final res = await _repository.createBooking({
        'model_id': model['id'],
        'price_ids': prices.map((p) => p['id']).toList(),
        if (unpricedIssues.isNotEmpty)
          'issue_ids': unpricedIssues.map((i) => i['id']).toList(),
        'service_mode': _mode,
        'store_id': _storeId,
        'booking_date': _date,
        'booking_slot': _slot,
        'street': streetController.text,
        'street2': street2Controller.text,
        'city': cityController.text,
        'zip': zipController.text,
        'note': noteController.text,
      });
      return (booking: res, validationError: null, error: null);
    } catch (e) {
      return (booking: null, validationError: null, error: e);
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
    noteController.dispose();
    streetController.dispose();
    street2Controller.dispose();
    cityController.dispose();
    zipController.dispose();
    super.dispose();
  }
}
