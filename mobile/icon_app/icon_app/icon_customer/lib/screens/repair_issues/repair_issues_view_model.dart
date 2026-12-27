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

  /// Those of [preselectedIssueIds] that have no price for this phone.
  final List<int> _chosenBefore = [];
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

  List<dynamic> get repairPrices =>
      (_model?['repair_prices'] as List?) ?? const [];

  /// The services without a price for this phone. One that was chosen on the way
  /// here stands first, also when the list of services did not arrive.
  List<dynamic> get unpricedIssues => [
    for (final id in _chosenBefore)
      _catalogIssues.firstWhere(
        (issue) => issue['id'] == id,
        orElse: () => {
          'id': id,
          'name': issueNames[id] ?? 'A repair you picked',
        },
      ),
    for (final issue in _catalogIssues)
      if (!_pricedIds.contains(issue['id']) &&
          !_chosenBefore.contains(issue['id']))
        issue,
  ];

  /// The one to show when the page opens, or null.
  int? get chosenWithoutPrice => _chosenBefore.firstOrNull;

  Set<Object?> get _pricedIds => {
    for (final price in repairPrices) (price['issue'] as Map?)?['id'],
  };

  int get selectedCount =>
      _selectedPriceIds.length + _selectedUnpricedIssueIds.length;

  /// "3 repairs", and how many of them the total says nothing about.
  String get countLabel {
    final n = selectedCount;
    final quotes =
        _selectedUnpricedIssueIds.length +
        selectedPrices.where((p) => ((p['price'] as num?) ?? 0) <= 0).length;
    return [
      n == 1 ? '1 repair' : '$n repairs',
      if (total > 0 && quotes > 0) '$quotes to quote',
    ].join(', ');
  }

  num get total => repairPrices
      .where((p) => _selectedPriceIds.contains(p['id']))
      .fold<num>(0, (sum, p) => sum + ((p['price'] as num?) ?? 0));

  List<dynamic> get selectedPrices =>
      repairPrices.where((p) => _selectedPriceIds.contains(p['id'])).toList();

  List<dynamic> get selectedUnpriced => unpricedIssues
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
        _chosenBefore.addAll(remaining.toSet());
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
