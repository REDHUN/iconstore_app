import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/di/service_locator.dart';
import '../../core/format.dart';
import '../../theme/theme.dart';
import '../../ui/components/components.dart';
import '../../ui/components/fit_labels.dart';
import '../../repositories/catalog_repository.dart';
import 'animations/animated_empty_state.dart';
import 'common.dart';
import 'design/icon_states.dart';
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

        return PopScope(
          canPop: brand == null && !showModels,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) vm.clearBrand();
          },
          child: Scaffold(
            backgroundColor: context.colors.surface,
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PageHeader(
                  brand == null ? title : 'Which ${brand['name']} phone?',
                  navy: true,
                  eyebrow: brand == null
                      ? (vm.isSell ? 'Step 1 of 4' : null)
                      : (vm.isSell ? 'Step 2 of 4' : 'Choose your model'),
                  onBack: brand != null || showModels ? vm.clearBrand : null,
                  bottom: vm.isSell
                      ? StepProgress(
                          labels: StepProgress.sell,
                          currentIndex: brand == null ? 0 : 1,
                        )
                      : null,
                ),
                Padding(
                  padding: AppSpacing.pageH,
                  child: SearchField(
                    filled: true,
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
                      : _BrandPage(onModel: onModel),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// "Get up to ₹67,000", or nothing: a phone nobody has priced yet is not worth
/// nought.
String? _upTo(Map<String, dynamic> model) {
  final price = model['max_buyback_price'];
  return price is num && price > 0 ? inr(price) : null;
}

/// A phone, with the outline of one until its picture arrives.
class _PhonePicture extends StatelessWidget {
  final Object? url;

  const _PhonePicture(this.url);

  @override
  Widget build(BuildContext context) => TilePicture(
    url?.toString(),
    fallback: Center(
      child: AppIcon(
        AppGlyph.phone,
        color: AppHome.halo(context.colors.textPrimary),
      ),
    ),
  );
}

/// Step 1: the phones everybody is selling, the brands, and what happens next.
class _BrandPage extends StatelessWidget {
  final void Function(BuildContext context, Map<String, dynamic> model) onModel;
  const _BrandPage({required this.onModel});

  static const _padding = EdgeInsets.only(
    top: AppSpacing.s32,
    bottom: AppSpacing.s32,
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DevicePickerViewModel>();
    if (vm.brandsError != null) {
      return ErrorView(vm.brandsError!, onRetry: vm.init);
    }
    if (vm.brandsLoading) {
      return Shimmer(
        child: ListView(
          padding: _padding,
          children: [
            const Padding(
              padding: AppSpacing.pageH,
              child: Align(
                alignment: Alignment.centerLeft,
                child: ShimmerLine(width: 180, height: 20),
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            _BrandGrid(
              count: AppExchange.brandColumns * 2,
              builder: (_) => const ShimmerBox(radius: AppRadius.panelR),
            ),
          ],
        ),
      );
    }
    // The shop lists a brand here only once one of its phones has a price. With
    // none at all, the page would be a gap over promises it cannot keep.
    if (vm.brands.isEmpty && vm.popular.isEmpty) {
      return IconEmptyState(
        kind: EmptyStateKind.search,
        title: 'Not available right now',
        message: vm.isSell
            ? 'We cannot give a price for old phones yet. '
                  'Please check again soon.'
            : 'There are no phones to choose from yet. '
                  'Please check again soon.',
        actionLabel: 'Try again',
        onAction: vm.init,
        compact: true,
      );
    }

    return ListView(
      padding: _padding,
      children: [
        if (vm.popular.isNotEmpty) ...[
          const _Heading('Popular right now'),
          _PopularRail(models: vm.popular, onModel: onModel),
          const SizedBox(height: AppSpacing.s32),
        ],
        if (vm.brands.isNotEmpty) ...[
          const _Heading('Choose your brand'),
          _BrandGrid(
            count: vm.brands.length,
            builder: (i) {
              final brand = Map<String, dynamic>.from(vm.brands[i] as Map);
              return _BrandTile(
                brand: brand,
                onTap: () {
                  AppHaptics.tap();
                  vm.selectBrand(brand);
                },
              );
            },
          ),
        ],
        if (vm.isSell) ...[
          const SizedBox(height: AppSpacing.s32),
          const _Heading('How it works'),
          const _HowSellingWorks(),
        ],
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  final String words;
  const _Heading(this.words);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.page,
      0,
      AppSpacing.page,
      AppSpacing.s16,
    ),
    child: Semantics(
      header: true,
      child: Text(words, style: context.text.sectionSmall),
    ),
  );
}

/// Shortcuts straight to a model. A rail rather than a wrap: a block of them
/// that reflows to three rows stops reading as a shortcut past the brands.
class _PopularRail extends StatelessWidget {
  final List<dynamic> models;
  final void Function(BuildContext context, Map<String, dynamic> model) onModel;

  const _PopularRail({required this.models, required this.onModel});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: AppSpacing.pageH,
    // Never more than four, so they can all be built, and all be as tall as the
    // tallest.
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, raw) in models.indexed) ...[
            if (i > 0) const SizedBox(width: AppSpacing.s12),
            _PopularCard(
              model: Map<String, dynamic>.from(raw as Map),
              onTap: (model) {
                AppHaptics.tap();
                onModel(context, model);
              },
            ),
          ],
        ],
      ),
    ),
  );
}

class _PopularCard extends StatelessWidget {
  final Map<String, dynamic> model;
  final ValueChanged<Map<String, dynamic>> onTap;

  const _PopularCard({required this.model, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final name = '${model['display_name']}';
    final up = _upTo(model);

    return AppPressableCard(
      onTap: () => onTap(model),
      semanticLabel: up == null ? name : '$name, get up to $up',
      child: Container(
        width: AppExchange.popularCard.width,
        constraints: BoxConstraints(minHeight: AppExchange.popularCard.height),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s12,
          vertical: AppSpacing.s8,
        ),
        decoration: BoxDecoration(
          borderRadius: AppRadius.panelR,
          border: Border.all(color: colors.border, width: AppSize.hairline),
        ),
        child: Row(
          children: [
            SizedBox.fromSize(
              size: AppExchange.popularPhoto,
              child: _PhonePicture(model['image']),
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.buttonSmall,
                  ),
                  if (up != null)
                    Text(
                      'Get up to $up',
                      style: text.caption.copyWith(color: colors.textSecondary),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Four to a row, or three where the type is too large for four.
class _BrandGrid extends StatelessWidget {
  final int count;
  final Widget Function(int index) builder;

  const _BrandGrid({required this.count, required this.builder});

  @override
  Widget build(BuildContext context) {
    final scale = AppMasthead.scaleOf(context);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: AppSpacing.pageH,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: scale < AppExchange.largeText
            ? AppExchange.brandColumns
            : AppExchange.brandColumnsLargeText,
        mainAxisSpacing: AppSpacing.grid,
        crossAxisSpacing: AppSpacing.grid,
        mainAxisExtent: AppExchange.brand * scale,
      ),
      itemCount: count,
      itemBuilder: (_, i) => builder(i),
    );
  }
}

class _BrandTile extends StatelessWidget {
  final Map<String, dynamic> brand;
  final VoidCallback onTap;

  const _BrandTile({required this.brand, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final logo = brand['logo'];
    final name = '${brand['name']}';
    final style = context.text.caption.copyWith(color: colors.textPrimary);
    // The first tile used to be painted dark and have its logo forced white
    // with a srcIn filter. It marked nothing — the first brand is not
    // selected or recommended — and the filter flattened any logo that was
    // not a transparent glyph into a solid white rectangle, which is what
    // Apple's became. Every brand is shown the same way.
    return AppPressableCard(
      onTap: onTap,
      semanticLabel: name,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s4,
          vertical: AppSpacing.s12,
        ),
        decoration: BoxDecoration(
          borderRadius: AppRadius.panelR,
          border: Border.all(color: colors.border, width: AppSize.hairline),
        ),
        child: LayoutBuilder(
          builder: (context, box) => Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (logo is String && logo.isNotEmpty) ...[
                SizedBox(
                  height: AppExchange.brandLogo,
                  child: TilePicture(logo),
                ),
                const SizedBox(height: AppSpacing.s8),
              ],
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                // Small enough for its longest word. A name of two words that
                // still does not fit ends in dots: shrunk to one line it could
                // not be read.
                textScaler: fitWords(
                  context,
                  labels: [name],
                  style: style,
                  room: box.maxWidth,
                ),
                style: style,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Step 2: the phones of one brand, or the ones a search found.
class _ModelList extends StatelessWidget {
  final void Function(BuildContext context, Map<String, dynamic> model) onModel;
  const _ModelList({required this.onModel});

  static const _padding = EdgeInsets.fromLTRB(
    AppSpacing.page,
    AppSpacing.s12,
    AppSpacing.page,
    AppSpacing.s32,
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DevicePickerViewModel>();

    if (vm.modelsLoading) {
      return Shimmer(
        child: ListView.separated(
          padding: _padding,
          itemCount: 8,
          separatorBuilder: (_, _) => const _RowRule(),
          itemBuilder: (_, _) => const _RowSkeleton(),
        ),
      );
    }
    if (vm.modelsError != null) {
      return ErrorView(vm.modelsError!, onRetry: vm.loadModels);
    }

    final tabs = vm.seriesOptions;
    final models = vm.visibleModels;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (tabs.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s12),
            child: SizedBox(
              height: AppSize.minTap,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: AppSpacing.pageH,
                itemCount: tabs.length + 1,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.s8),
                itemBuilder: (_, i) {
                  final label = i == 0 ? 'All models' : tabs[i - 1];
                  final value = i == 0 ? null : tabs[i - 1];
                  return AppFilterChip(
                    label: label,
                    filled: true,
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
              // Ruled rows with no box round them: this is one list to run an
              // eye down, and a border turns scanning into reading.
              : ListView.separated(
                  padding: _padding,
                  itemCount: models.length,
                  separatorBuilder: (_, _) => const _RowRule(),
                  itemBuilder: (_, i) {
                    final model = Map<String, dynamic>.from(models[i] as Map);
                    return _ModelRow(
                      model: model,
                      isSell: vm.isSell,
                      onTap: () {
                        AppHaptics.tap();
                        onModel(context, model);
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _RowRule extends StatelessWidget {
  const _RowRule();

  @override
  Widget build(BuildContext context) => Divider(
    height: AppSize.hairline,
    thickness: AppSize.hairline,
    color: context.colors.borderHairline,
  );
}

class _RowSkeleton extends StatelessWidget {
  const _RowSkeleton();

  @override
  Widget build(BuildContext context) => SizedBox(
    height: AppExchange.modelRow,
    child: Row(
      children: [
        ShimmerBox(
          width: AppExchange.modelTile.width,
          height: AppExchange.modelTile.height,
          radius: AppRadius.buttonR,
        ),
        const SizedBox(width: AppSpacing.s16),
        const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShimmerLine(width: 170, height: 15),
            SizedBox(height: AppSpacing.s8),
            ShimmerLine(width: 110, height: 12),
          ],
        ),
      ],
    ),
  );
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
    final up = _upTo(model);

    return AppPressable(
      onTap: onTap,
      semanticLabel: !isSell
          ? '$name, see repair prices'
          : up == null
          ? name
          : '$name, get up to $up',
      isButton: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppExchange.modelRow),
        child: Row(
          children: [
            Container(
              width: AppExchange.modelTile.width,
              height: AppExchange.modelTile.height,
              padding: AppExchange.modelPhoto,
              decoration: BoxDecoration(
                color: colors.surfaceMuted,
                borderRadius: AppRadius.buttonR,
              ),
              child: _PhonePicture(model['image']),
            ),
            const SizedBox(width: AppSpacing.s16),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.buttonSmall,
                    ),
                    if (!isSell)
                      Text('See repair prices', style: text.bodySmall)
                    else if (up != null)
                      Text.rich(
                        TextSpan(
                          text: 'Get up to ',
                          children: [
                            TextSpan(
                              text: up,
                              style: text.label.copyWith(color: colors.success),
                            ),
                          ],
                        ),
                        style: text.bodySmall,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            AppIcon(
              AppGlyph.chevronRight,
              size: AppSize.icon,
              color: colors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// Three numbered steps: quote, pickup, payment.
///
/// It answers the question a first-time seller actually has — what happens
/// after I tap — before they have committed to anything.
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
    final bullet = AppExchange.bullet * AppMasthead.scaleOf(context);

    return Padding(
      padding: AppSpacing.pageH,
      child: Column(
        children: [
          for (final (i, step) in _steps.indexed) ...[
            if (i > 0) const SizedBox(height: AppSpacing.s20),
            MergeSemantics(
              child: Row(
                children: [
                  Container(
                    width: bullet,
                    height: bullet,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.surfaceInverse,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${i + 1}',
                      style: text.label.copyWith(color: colors.textOnInverse),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(step.$1, style: text.buttonSmall),
                        Text(step.$2, style: text.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
