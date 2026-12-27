import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/catalog_repository.dart';
import '../../screens/repair_landing/widgets/repair_search.dart';
import '../../screens/sell_start/widgets/sell_brand_page.dart';
import '../../screens/sell_start/widgets/sell_model_page.dart';
import '../../theme/theme.dart';
import 'common.dart';

/// ViewModel managing brand & model search and selection for [DevicePickerScreen].
class DevicePickerViewModel extends ChangeNotifier {
  final CatalogRepository _catalog;
  final String service;

  DevicePickerViewModel({required this.service, CatalogRepository? catalog})
    : _catalog = catalog ?? resolve<CatalogRepository>();

  final TextEditingController searchController = TextEditingController();

  bool _brandsLoading = true;
  Object? _brandsError;
  List<dynamic> _brands = const [];
  List<dynamic> _popular = const [];

  Map<String, dynamic>? _selectedBrand;
  bool _modelsLoading = false;
  Object? _modelsError;
  List<dynamic>? _models;

  bool get isSell => service == 'sell';
  bool get brandsLoading => _brandsLoading;
  Object? get brandsError => _brandsError;
  List<dynamic> get brands => _brands;
  List<dynamic> get popular => _popular;

  Map<String, dynamic>? get selectedBrand => _selectedBrand;
  bool get modelsLoading => _modelsLoading;
  Object? get modelsError => _modelsError;
  List<dynamic>? get models => _models;

  bool get showingModels =>
      (_selectedBrand != null || searchController.text.trim().isNotEmpty) &&
      (_modelsLoading || _models != null || _modelsError != null);

  String? _series;

  /// The series tab in force, or null for all of them.
  String? get series => _series;

  /// The series the loaded models fall into, in the order they first appear,
  /// which is the order the catalogue sent them — newest first.
  ///
  /// Read off the models rather than fetched: a tab for a series with nothing
  /// under it is a dead end, and the catalogue already says which series each
  /// phone belongs to.
  List<String> get seriesOptions {
    final seen = <String>[];
    for (final m in _models ?? const []) {
      final s = m['series']?.toString().trim();
      if (s != null && s.isNotEmpty && s != 'false' && !seen.contains(s)) {
        seen.add(s);
      }
    }
    // One tab beside "All models" filters nothing.
    return seen.length > 1 ? seen : const [];
  }

  /// The models to show, after the series tab.
  List<dynamic> get visibleModels {
    final all = _models ?? const [];
    if (_series == null) return all;
    return all.where((m) => '${m['series']}' == _series).toList();
  }

  void selectSeries(String? value) {
    _series = value;
    notifyListeners();
  }

  Future<void> init() async {
    _brandsLoading = true;
    _brandsError = null;
    notifyListeners();
    try {
      final brandsFuture = _catalog.fetchBrands(service);
      final popularFuture = isSell
          ? _catalog.fetchPopularSellModels()
          : Future.value(const []);
      _brands = await brandsFuture;
      _popular = await popularFuture;
    } catch (e) {
      _brandsError = e;
    } finally {
      _brandsLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectBrand(Map<String, dynamic> brand) async {
    _selectedBrand = brand;
    searchController.clear();
    await loadModels();
  }

  Future<void> loadModels() async {
    _modelsLoading = true;
    _modelsError = null;
    notifyListeners();
    try {
      _models = await _catalog.fetchModels(
        service: service,
        brandId: _selectedBrand?['id'] as int?,
        query: searchController.text.trim(),
      );
      // A new list is a new set of series, and a tab held over from the last
      // brand silently shows nothing.
      _series = null;
    } catch (e) {
      _modelsError = e;
    } finally {
      _modelsLoading = false;
      notifyListeners();
    }
  }

  void onSearchChanged(String value) {
    if (value.trim().isEmpty && _selectedBrand == null) {
      _models = null;
      _modelsError = null;
      notifyListeners();
    }
  }

  void clearBrand() {
    _selectedBrand = null;
    searchController.clear();
    _models = null;
    _modelsError = null;
    _series = null;
    notifyListeners();
  }

  bool _disposed = false;

  /// An answer that arrives after the page was left has nobody to tell.
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    searchController.dispose();
    super.dispose();
  }
}

/// Steps 1 and 2 of selling a phone: search or pick a brand, then pick a model.
/// Returns the chosen model map via [onModel].
class DevicePickerScreen extends StatelessWidget {
  final String service; // sell | repair
  final String title;
  final void Function(BuildContext context, Map<String, dynamic> model) onModel;

  const DevicePickerScreen({
    super.key,
    required this.service,
    required this.title,
    required this.onModel,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => DevicePickerViewModel(service: service)..init(),
      child: _DevicePickerBody(title: title, onModel: onModel),
    );
  }
}

class _DevicePickerBody extends StatefulWidget {
  final String title;
  final void Function(BuildContext context, Map<String, dynamic> model) onModel;

  const _DevicePickerBody({required this.title, required this.onModel});

  @override
  State<_DevicePickerBody> createState() => _DevicePickerBodyState();
}

class _DevicePickerBodyState extends State<_DevicePickerBody> {
  /// The search stands on both pages. With the key it is one and the same, and
  /// somebody who empties it and types on keeps the keyboard.
  final _search = GlobalKey();

  void _open(Map<String, dynamic> model) {
    AppHaptics.tap();
    widget.onModel(context, model);
  }

  @override
  Widget build(BuildContext context) => Consumer<DevicePickerViewModel>(
    builder: (context, vm, _) {
      final brand = vm.selectedBrand;
      final showModels = brand != null || vm.showingModels;
      final search = RepairSearch(
        key: _search,
        controller: vm.searchController,
        hint: brand == null
            ? 'Search your model, e.g. iPhone 13'
            : 'Search ${brand['name']} models',
        height: showModels ? AppRepair.search : AppSell.search,
        raised: !showModels,
        onSubmitted: vm.loadModels,
        onChanged: vm.onSearchChanged,
        onClear: () {
          vm.searchController.clear();
          brand == null ? vm.onSearchChanged('') : vm.loadModels();
        },
      );
      return PopScope(
        canPop: !showModels,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) vm.clearBrand();
        },
        child: showModels
            ? SellModelPage(title: widget.title, search: search, onModel: _open)
            : SellBrandPage(
                title: widget.title,
                search: search,
                onModel: _open,
              ),
      );
    },
  );
}
