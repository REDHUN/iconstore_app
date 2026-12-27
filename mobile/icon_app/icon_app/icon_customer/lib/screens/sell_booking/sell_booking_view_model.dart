import 'package:flutter/material.dart';

import '../../core/booking_slots.dart';
import '../../core/di/service_locator.dart';
import '../../repositories/sell_repository.dart';
import '../../state/auth_state.dart';

/// Holds sell-pickup address, slot, store, payout mode, and submission logic.
class SellBookingViewModel extends ChangeNotifier {
  final SellRepository _repository;
  final DateTime Function() _clock;
  final Map<String, dynamic> variant;
  final List<int> optionIds;

  late final TextEditingController streetController;
  late final TextEditingController street2Controller;
  late final TextEditingController cityController;
  late final TextEditingController zipController;
  final TextEditingController upiController = TextEditingController();

  String _mode = 'pickup';
  late String? _date = tomorrow(now);
  String? _slot = '09_12';
  String _payout = 'upi';
  int? _storeId;
  bool _busy = false;
  bool _disposed = false;

  SellBookingViewModel({
    required AuthState authState,
    required this.variant,
    required this.optionIds,
    SellRepository? repository,
    this._clock = DateTime.now,
  }) : _repository = repository ?? resolve<SellRepository>() {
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
  String get payout => _payout;
  int? get storeId => _storeId;
  bool get busy => _busy;

  /// The time it is, for what can still be chosen.
  DateTime get now => _clock();

  void setMode(String value) {
    if (_mode == value) return;
    _mode = value;
    notifyListeners();
  }

  void setDate(String? value) {
    _date = value;
    _slot = slotOn(value, _slot, now);
    notifyListeners();
  }

  void setSlot(String? value) {
    _slot = value;
    notifyListeners();
  }

  void setPayout(String value) {
    if (_payout == value) return;
    _payout = value;
    notifyListeners();
  }

  void setStoreId(int? value) {
    _storeId = value;
    notifyListeners();
  }

  Future<
    ({Map<String, dynamic>? request, String? validationError, Object? error})
  >
  submit({required bool formValid}) async {
    if (_mode == 'pickup' && !formValid) {
      return (request: null, validationError: null, error: null);
    }
    if (_mode == 'store' && _storeId == null) {
      return (request: null, validationError: 'Choose a store', error: null);
    }
    // Looked at again now: the page may have been open since before it began.
    if (_mode == 'pickup') {
      if (slotProblem(_date, _slot, now) case final problem?) {
        _slot = null;
        notifyListeners();
        return (request: null, validationError: problem, error: null);
      }
    }

    _busy = true;
    notifyListeners();
    try {
      final res = await _repository.createSellRequest({
        'variant_id': variant['id'],
        'option_ids': optionIds,
        'service_mode': _mode,
        'street': streetController.text,
        'street2': street2Controller.text,
        'city': cityController.text,
        'zip': zipController.text,
        'pickup_date': _date,
        'pickup_slot': _slot,
        'store_id': _storeId,
        'payout_method': _payout,
        'upi_id': upiController.text.trim(),
      });
      return (request: res, validationError: null, error: null);
    } catch (e) {
      return (request: null, validationError: null, error: e);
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
    streetController.dispose();
    street2Controller.dispose();
    cityController.dispose();
    zipController.dispose();
    upiController.dispose();
    super.dispose();
  }
}
