import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';

import '../../core/di/service_locator.dart';
import '../../core/format.dart';
import '../../theme/theme.dart';
import '../../ui/components/components.dart';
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
        final colors = context.colors;
        final brand = vm.selectedBrand;
        final showModels = vm.showingModels;
        final header = brand == null
            ? PageHeader(
                title,
                eyebrow: vm.isSell ? 'Step 1 of 4' : null,
                onBack: showModels ? vm.clearBrand : null,
                bottom: vm.isSell
                    ? const StepProgress(
                        labels: StepProgress.sell,
                        currentIndex: 0,
                      )
                    : null,
              )
            : PageHeader(
                'Which ${brand['name']} phone?',
                eyebrow: vm.isSell ? 'Step 2 of 4' : 'Choose your model',
                onBack: vm.clearBrand,
                bottom: vm.isSell
                    ? const StepProgress(
                        labels: StepProgress.sell,
                        currentIndex: 1,
                      )
                    : null,
              );

        return PopScope(
          canPop: brand == null && !showModels,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) vm.clearBrand();
          },
          child: Scaffold(
            backgroundColor: colors.surface,
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.s16,
                    AppSpacing.page,
                    0,
                  ),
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
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Text(
            '${vm.brandsError}',
            textAlign: TextAlign.center,
            style: context.text.body,
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.s24,
        AppSpacing.page,
        AppSpacing.s32,
      ),
      children: [
        if (vm.popular.isNotEmpty) ...[
          const Eyebrow('Popular right now'),
          const SizedBox(height: AppSpacing.s12),
          // A rail rather than a wrap: these are shortcuts past the brand
          // grid, and a block of them that reflows to three rows stops
          // reading as a shortcut.
          SizedBox(
            height: AppSize.chip + AppSpacing.s16,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              itemCount: vm.popular.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.s8),
              itemBuilder: (_, i) {
                final m = Map<String, dynamic>.from(vm.popular[i] as Map);
                return _PopularPill(
                  model: m,
                  onTap: () {
                    AppHaptics.tap();
                    onModel(context, m);
                  },
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
        ],
        const Eyebrow('Choose your brand'),
        const SizedBox(height: AppSpacing.s12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: AppSpacing.s12,
            crossAxisSpacing: AppSpacing.s12,
            mainAxisExtent: 88,
          ),
          itemCount: vm.brands.length,
          itemBuilder: (_, i) => _BrandTile(
            brand: Map<String, dynamic>.from(vm.brands[i] as Map),
            onTap: () {
              AppHaptics.tap();
              vm.selectBrand(Map<String, dynamic>.from(vm.brands[i] as Map));
            },
          ),
        ),
        if (vm.isSell) ...[
          const SizedBox(height: AppSpacing.s24),
          const _HowSellingWorks(),
        ],
      ],
    );
  }
}

/// A shortcut straight to a model everybody is selling this week.
class _PopularPill extends StatelessWidget {
  final Map<String, dynamic> model;
  final VoidCallback onTap;

  const _PopularPill({required this.model, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppPressable(
      onTap: onTap,
      semanticLabel: '${model['display_name']}',
      isButton: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s8,
          AppSpacing.s8,
          AppSpacing.s16,
          AppSpacing.s8,
        ),
        decoration: BoxDecoration(
          borderRadius: AppRadius.chipR,
          border: Border.all(color: colors.border, width: AppSize.hairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: AppSize.icon + AppSpacing.s8,
              child: AppImagePanel(
                url: model['image']?.toString(),
                bordered: false,
                emptyLabel: '',
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Text('${model['display_name']}', style: context.text.label),
          ],
        ),
      ),
    );
  }
}

class _BrandTile extends StatelessWidget {
  final Map<String, dynamic> brand;
  final VoidCallback onTap;

  const _BrandTile({required this.brand, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final logo = brand['logo'];
    // The first tile used to be painted dark and have its logo forced white
    // with a srcIn filter. It marked nothing — the first brand is not
    // selected or recommended — and the filter flattened any logo that was
    // not a transparent glyph into a solid white rectangle, which is what
    // Apple's became. Every brand is shown the same way.
    return AppCard(
      onTap: onTap,
      semanticLabel: '${brand['name']}',
      padding: const EdgeInsets.all(AppSpacing.s12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: logo is String && logo.isNotEmpty
                ? Image(image: CachedNetworkImageProvider(logo))
                : const SizedBox.shrink(),
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            '${brand['name']}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.caption,
          ),
        ],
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
    final colors = context.colors;

    if (vm.modelsLoading) {
      return const ShimmerList(
        count: 6,
        itemHeight: 72,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.s16,
          AppSpacing.page,
          AppSpacing.s24,
        ),
      );
    }
    if (vm.modelsError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Text(
            '${vm.modelsError}',
            textAlign: TextAlign.center,
            style: context.text.body,
          ),
        ),
      );
    }

    final tabs = vm.seriesOptions;
    final models = vm.visibleModels;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (tabs.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s16),
            child: SizedBox(
              height: AppSize.chip,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                itemCount: tabs.length + 1,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.s8),
                itemBuilder: (_, i) {
                  final label = i == 0 ? 'All models' : tabs[i - 1];
                  final value = i == 0 ? null : tabs[i - 1];
                  return AppFilterChip(
                    label: label,
                    state: vm.series == value
                        ? AppChipState.selected
                        : AppChipState.unselected,
                    onTap: () {
                      AppHaptics.tap();
                      vm.selectSeries(value);
                    },
                  );
                },
              ),
            ),
          ),
        Expanded(
          child: models.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.page),
                    child: Text(
                      'No models found.\nTry another search.',
                      textAlign: TextAlign.center,
                      style: context.text.body,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.s16,
                    AppSpacing.page,
                    AppSpacing.s32,
                  ),
                  children: [
                    // One card with ruled rows, not a stack of cards: these
                    // are one list to run an eye down, and a border around
                    // each row turns scanning into reading.
                    AppCard(
                      padding: EdgeInsets.zero,
                      radius: AppRadius.panel,
                      child: Column(
                        children: [
                          for (var i = 0; i < models.length; i++) ...[
                            if (i > 0)
                              Divider(
                                height: AppSize.hairline,
                                color: colors.borderHairline,
                              ),
                            _ModelRow(
                              model: Map<String, dynamic>.from(
                                models[i] as Map,
                              ),
                              isSell: vm.isSell,
                              onTap: () {
                                AppHaptics.tap();
                                onModel(
                                  context,
                                  Map<String, dynamic>.from(models[i] as Map),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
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
    final colors = context.colors;
    final text = context.text;
    final name = '${model['display_name']}';
    final up = inr(model['max_buyback_price']);

    return AppPressable(
      onTap: onTap,
      semanticLabel: isSell
          ? '$name, get up to $up'
          : '$name, see repair prices',
      isButton: true,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s12),
        child: Row(
          children: [
            SizedBox(
              width: AppSize.iconCircle + AppSpacing.s16,
              child: AppImagePanel(
                url: model['image'] as String?,
                radius: AppRadius.small,
                emptyLabel: '',
              ),
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: text.productName, maxLines: 2),
                  const SizedBox(height: AppSpacing.s4),
                  if (isSell)
                    Text.rich(
                      TextSpan(
                        text: 'Get up to ',
                        children: [TextSpan(text: up, style: text.bodyStrong)],
                      ),
                      style: text.bodySmall,
                    )
                  else
                    Text('See repair prices', style: text.bodySmall),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: AppSize.iconLg,
              color: colors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// Three numbered steps on a connecting line: quote, pickup, payment.
///
/// It answers the question a first-time seller actually has — what happens
/// after I tap — before they have committed to anything.
/// ─────────────────────────────────────────────────────────────────────────────
class _HowSellingWorks extends StatelessWidget {
  const _HowSellingWorks();

  static const _steps = [
    ('Instant quote', 'Price in under a minute'),
    ('Free pickup', 'At your door, on your slot'),
    ('Paid by UPI', 'On the spot, at pickup'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;

    Widget bullet(int i) => Container(
      width: AppSize.icon + AppSpacing.s16,
      height: AppSize.icon + AppSpacing.s16,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.surfaceInverse,
        shape: BoxShape.circle,
      ),
      child: Text(
        '${i + 1}',
        style: text.buttonSmall.copyWith(color: colors.textOnInverse),
      ),
    );

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s16),
      radius: AppRadius.panel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Eyebrow('How it works'),
          const SizedBox(height: AppSpacing.s16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < _steps.length; i++)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          bullet(i),
                          // The line reaches to the next bullet, so the three
                          // read as one journey rather than three facts.
                          if (i < _steps.length - 1)
                            Expanded(
                              child: Container(
                                height: AppSize.hairline,
                                color: colors.border,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.s8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_steps[i].$1, style: text.label),
                            Text(_steps[i].$2, style: text.caption),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
