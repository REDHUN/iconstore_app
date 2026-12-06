import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/di/service_locator.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../repositories/catalog_repository.dart';
import 'common.dart';
import 'shimmer.dart';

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
    notifyListeners();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }
}

/// Step 1 of sell / repair: search or pick a brand, then pick a model.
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

class _DevicePickerBody extends StatelessWidget {
  final String title;
  final void Function(BuildContext context, Map<String, dynamic> model) onModel;

  const _DevicePickerBody({required this.title, required this.onModel});

  @override
  Widget build(BuildContext context) {
    return Consumer<DevicePickerViewModel>(
      builder: (context, vm, _) {
        final brand = vm.selectedBrand;
        final showModels = vm.showingModels;
        final header = brand == null
            ? PageHeader(
                title,
                onBack: showModels ? vm.clearBrand : null,
                bottom: vm.isSell
                    ? const StepProgress(step: 1, labels: StepProgress.sell)
                    : null,
              )
            : PageHeader(
                'Which ${brand['name']} phone?',
                eyebrow: vm.isSell ? 'Step 2 of 4' : 'Choose your model',
                onBack: vm.clearBrand,
                bottom: vm.isSell ? const StepProgress(step: 2) : null,
              );

        return PopScope(
          canPop: brand == null && !showModels,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) vm.clearBrand();
          },
          child: Scaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: SearchField(
                    controller: vm.searchController,
                    hint: brand == null
                        ? 'Search your model, e.g. iPhone 13'
                        : 'Search ${brand['name']} models',
                    onSubmitted: (_) => vm.loadModels(),
                    onChanged: vm.onSearchChanged,
                  ),
                ),
                Expanded(
                  child: showModels
                      ? _ModelList(onModel: onModel)
                      : _BrandGrid(onModel: onModel),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BrandGrid extends StatelessWidget {
  final void Function(BuildContext context, Map<String, dynamic> model) onModel;
  const _BrandGrid({required this.onModel});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DevicePickerViewModel>();
    if (vm.brandsLoading) return const ShimmerBrandGrid();
    if (vm.brandsError != null) {
      return Center(
        child: Text('${vm.brandsError}', textAlign: TextAlign.center),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
      children: [
        if (vm.popular.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const GroupLabel('Popular right now'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in vm.popular)
                      Pill(
                        '${m['display_name']}',
                        onTap: () => onModel(
                          context,
                          Map<String, dynamic>.from(m as Map),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        const GroupLabel('Choose your brand'),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: 76,
          ),
          itemCount: vm.brands.length,
          itemBuilder: (_, i) => _BrandTile(
            brand: Map<String, dynamic>.from(vm.brands[i] as Map),
            dark: i == 0,
            onTap: () {
              AppHaptics.tap();
              vm.selectBrand(Map<String, dynamic>.from(vm.brands[i] as Map));
            },
          ),
        ),
        if (vm.isSell) ...[
          const SizedBox(height: 22),
          const _HowSellingWorks(),
        ],
      ],
    );
  }
}

class _BrandTile extends StatelessWidget {
  final Map<String, dynamic> brand;
  final bool dark;
  final VoidCallback onTap;

  const _BrandTile({
    required this.brand,
    required this.dark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final logo = brand['logo'];
    return Material(
      color: dark ? IconPalette.primary : AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: dark
            ? BorderSide.none
            : const BorderSide(color: IconColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Center(
          child: logo is String && logo.isNotEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  child: dark
                      ? ColorFiltered(
                          colorFilter: const ColorFilter.mode(
                            AppColors.white,
                            BlendMode.srcIn,
                          ),
                          child: Image.network(logo),
                        )
                      : Image.network(logo),
                )
              : Text(
                  '${brand['name']}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                    color: dark ? AppColors.white : IconPalette.textPrimary,
                  ),
                ),
        ),
      ),
    );
  }
}

class _ModelList extends StatelessWidget {
  final void Function(BuildContext context, Map<String, dynamic> model) onModel;
  const _ModelList({required this.onModel});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DevicePickerViewModel>();
    if (vm.modelsLoading) {
      return const ShimmerList(
        count: 6,
        itemHeight: 72,
        padding: EdgeInsets.fromLTRB(20, 16, 20, 24),
      );
    }
    if (vm.modelsError != null) {
      return Center(
        child: Text('${vm.modelsError}', textAlign: TextAlign.center),
      );
    }
    final models = vm.models ?? const [];
    if (models.isEmpty) {
      return const Center(
        child: Text(
          'No models found.\nTry another search.',
          textAlign: TextAlign.center,
          style: TextStyle(color: IconColors.muted),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      itemCount: models.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final m = Map<String, dynamic>.from(models[i] as Map);
        return _ModelRow(
          model: m,
          isSell: vm.isSell,
          onTap: () {
            AppHaptics.tap();
            onModel(context, m);
          },
        );
      },
    );
  }
}

class _ModelRow extends StatelessWidget {
  final Map<String, dynamic> model;
  final bool isSell;
  final VoidCallback onTap;

  const _ModelRow({
    required this.model,
    required this.isSell,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: IconColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 72,
                child: ImagePanel(image: model['image'] as String?, height: 80),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${model['display_name']}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (isSell) ...[
                      const SizedBox(height: 4),
                      const Text(
                        'Get up to',
                        style: TextStyle(fontSize: 12, color: IconColors.muted),
                      ),
                      Text(
                        inr(model['max_buyback_price']),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: IconColors.success,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ] else
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text(
                          'See repair prices',
                          style: TextStyle(
                            fontSize: 12,
                            color: IconColors.muted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: IconColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _HowSellingWorks extends StatelessWidget {
  const _HowSellingWorks();

  @override
  Widget build(BuildContext context) {
    Widget step(int n, String text) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: IconPalette.primary,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$n',
              style: const TextStyle(
                color: IconColors.lime,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              height: 1.35,
              color: IconColors.body,
            ),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: IconColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          step(1, 'Get an instant quote'),
          const SizedBox(width: 10),
          step(2, 'Free pickup at your door'),
          const SizedBox(width: 10),
          step(3, 'Paid by UPI on the spot'),
        ],
      ),
    );
  }
}
