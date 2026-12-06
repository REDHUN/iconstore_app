import 'package:flutter/material.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/repair_repository.dart';

/// Holds state and catalog loading for the Repair landing page.
class RepairLandingViewModel extends ChangeNotifier {
  final RepairRepository _repository;
  final ScrollController scrollController = ScrollController();

  final Map<int, String> _issueNames = {};

  List<dynamic> _issues = const [];
  bool _issuesLoading = true;
  Object? _issuesError;

  List<dynamic> _brands = const [];
  bool _brandsLoading = true;
  Object? _brandsError;

  String _mode = 'doorstep';
  String _note = '';
  int? _storeId;
  bool _disposed = false;

  RepairLandingViewModel({RepairRepository? repository})
    : _repository = repository ?? resolve<RepairRepository>();

  List<dynamic> get issues => _issues;
  bool get issuesLoading => _issuesLoading;
  Object? get issuesError => _issuesError;

  List<dynamic> get brands => _brands;
  bool get brandsLoading => _brandsLoading;
  Object? get brandsError => _brandsError;

  Map<int, String> get issueNames => Map.unmodifiable(_issueNames);
  String get mode => _mode;
  String get note => _note;
  int? get storeId => _storeId;

  bool get hasPlace => _mode != 'store' || _storeId != null;

  Future<void> init() async {
    loadIssues();
    loadBrands();
  }

  Future<T> _withRetry<T>(Future<T> Function() fn) async {
    try {
      return await fn();
    } catch (_) {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (_disposed) rethrow;
      return await fn();
    }
  }

  Future<void> loadIssues() async {
    _issuesLoading = true;
    _issuesError = null;
    notifyListeners();
    try {
      final result = await _withRetry(_repository.fetchIssues);
      if (_disposed) return;
      _issues = result;
      _issueNames.clear();
      for (final i in result) {
        _issueNames[i['id'] as int] = '${i['name']}';
      }
    } catch (e) {
      if (_disposed) return;
      _issuesError = e;
    } finally {
      if (!_disposed) {
        _issuesLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadBrands() async {
    _brandsLoading = true;
    _brandsError = null;
    notifyListeners();
    try {
      final result = await _withRetry(_repository.fetchBrands);
      if (_disposed) return;
      _brands = result;
    } catch (e) {
      if (_disposed) return;
      _brandsError = e;
    } finally {
      if (!_disposed) {
        _brandsLoading = false;
        notifyListeners();
      }
    }
  }

  void setNote(String value) {
    _note = value;
    notifyListeners();
  }

  void setMode(String value) {
    if (_mode == value) return;
    _mode = value;
    notifyListeners();
  }

  void setStoreId(int? id) {
    if (_storeId == id) return;
    _storeId = id;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    scrollController.dispose();
    super.dispose();
  }
}
