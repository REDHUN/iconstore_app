import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/repair_repository.dart';

/// Loads priced repair options and fallback catalog issues for a phone model.
class RepairIssuesViewModel extends ChangeNotifier {
  final int modelId;
  final List<int> preselectedIssueIds;
  final Map<int, String> issueNames;
  final RepairRepository _repository;

  bool _loading = true;
  Object? _error;
  Map<String, dynamic>? _model;
  List<dynamic> _catalogIssues = const [];
  final Set<int> _selectedPriceIds = {};
  final Set<int> _selectedUnpricedIssueIds = {};
  final List<String> _unpriced = [];
  bool _preselected = false;
  bool _disposed = false;

  RepairIssuesViewModel({
    required this.modelId,
    this.preselectedIssueIds = const [],
    this.issueNames = const {},
    RepairRepository? repository,
  }) : _repository = repository ?? resolve<RepairRepository>();

  bool get loading => _loading;
  Object? get error => _error;
  Map<String, dynamic>? get model => _model;
  Set<int> get selectedPriceIds => Set.unmodifiable(_selectedPriceIds);
  Set<int> get selectedUnpricedIssueIds =>
      Set.unmodifiable(_selectedUnpricedIssueIds);
  List<String> get unpriced => List.unmodifiable(_unpriced);

  List<dynamic> get repairPrices =>
      (_model?['repair_prices'] as List?) ?? const [];

  /// Catalog issues that do not have a fixed price entry for this model.
  List<dynamic> get unpricedIssues {
    final pricedIds = repairPrices
        .map((p) => (p['issue'] as Map?)?['id'])
        .whereType<int>()
        .toSet();
    return _catalogIssues
        .where((i) => !pricedIds.contains(i['id'] as int?))
        .toList();
  }

  int get selectedCount =>
      _selectedPriceIds.length + _selectedUnpricedIssueIds.length;

  num get total => repairPrices
      .where((p) => _selectedPriceIds.contains(p['id']))
      .fold<num>(0, (sum, p) => sum + ((p['price'] as num?) ?? 0));

  List<dynamic> get selectedPrices =>
      repairPrices.where((p) => _selectedPriceIds.contains(p['id'])).toList();

  List<dynamic> get selectedUnpriced => _catalogIssues
      .where((i) => _selectedUnpricedIssueIds.contains(i['id']))
      .toList();

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _repository.fetchModelDetail(modelId),
        _repository.fetchIssues().catchError((_) => const <dynamic>[]),
      ]);
      if (_disposed) return;
      final m = results[0] as Map<String, dynamic>;
      _model = m;
      _catalogIssues = results[1] as List<dynamic>;

      if (!_preselected) {
        _preselected = true;
        final pricedIssueIds = <int>{};
        for (final p in (m['repair_prices'] as List? ?? const [])) {
          final issueId = p['issue']['id'] as int;
          pricedIssueIds.add(issueId);
          if (preselectedIssueIds.contains(issueId)) {
            _selectedPriceIds.add(p['id'] as int);
          }
        }
        final remaining = preselectedIssueIds
            .where((id) => !pricedIssueIds.contains(id))
            .toList();
        _selectedUnpricedIssueIds.addAll(remaining);
        _unpriced
          ..clear()
          ..addAll(
            remaining
                .map((id) => issueNames[id] ?? 'A repair you picked')
                .toSet(),
          );
      }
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

  void togglePrice(int priceId) {
    if (!_selectedPriceIds.remove(priceId)) {
      _selectedPriceIds.add(priceId);
    }
    notifyListeners();
  }

  void toggleUnpricedIssue(int issueId) {
    if (!_selectedUnpricedIssueIds.remove(issueId)) {
      _selectedUnpricedIssueIds.add(issueId);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
