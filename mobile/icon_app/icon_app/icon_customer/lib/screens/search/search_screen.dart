import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/design/icon_states.dart';
import '../../theme/theme.dart';
import '../../ui/components/components.dart';
import '../product_details/product_details_screen.dart';
import 'search_filters.dart';
import 'search_view_model.dart';
import 'widgets/search_filter_sheet.dart';
import 'widgets/search_landing.dart';
import 'widgets/search_empty_state.dart';

/// Debounced store search, with the filters that narrow what came back.
class SearchScreen extends StatelessWidget {
  final String? initialQuery;
  final bool showBack;

  const SearchScreen({super.key, this.initialQuery, this.showBack = true});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SearchViewModel(initialQuery: initialQuery),
      child: _SearchView(showBack: showBack, initialQuery: initialQuery),
    );
  }
}

class _SearchView extends StatelessWidget {
  final bool showBack;
  final String? initialQuery;

  const _SearchView({required this.showBack, this.initialQuery});

  void _open(BuildContext context, Map<String, dynamic> product) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductScreen(
          productId: product['id'] as int,
          heroTag: 'product-image-search-${product['id']}',
        ),
      ),
    );
  }

  Future<void> _openFilters(BuildContext context) async {
    final vm = context.read<SearchViewModel>();
    final next = await showSearchFilterSheet(
      context,
      filters: vm.filters,
      products: vm.allResults,
    );
    if (next != null) vm.filters = next;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final vm = context.read<SearchViewModel>();

    return Scaffold(
      backgroundColor: colors.pageGround,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.s8,
                AppSpacing.page,
                AppSpacing.s12,
              ),
              child: Row(
                children: [
                  if (showBack) ...[
                    IconCircleButton(
                      icon: Icons.arrow_back_rounded,
                      semanticLabel: 'Back',
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                  ],
                  Expanded(
                    child: SearchField(
                      controller: vm.controller,
                      autofocus: showBack && initialQuery == null,
                      onChanged: vm.onChanged,
                      onSubmitted: vm.submit,
                      onClear: vm.clearSearch,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Consumer<SearchViewModel>(
                builder: (context, state, _) {
                  if (state.error != null) {
                    return IconErrorState(
                      error: state.error,
                      onRetry: state.retry,
                    );
                  }
                  if (state.loading && state.results == null) {
                    return const IconSkeletonLoader(IconSkeleton.productGrid);
                  }
                  if (state.results == null) {
                    return SearchLanding(
                      recentSearches: state.recent,
                      suggestedBrands: SearchViewModel.suggestedBrands,
                      onSelectQuery: state.submit,
                      onClearHistory: state.clearHistory,
                    );
                  }

                  final results = state.results!;

                  return CustomScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      SliverToBoxAdapter(
                        child: _FilterRow(
                          filters: state.filters,
                          onOpenFilters: () => _openFilters(context),
                          onRemove: state.toggleFilter,
                          onClearAll: state.clearFilters,
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.page,
                            AppSpacing.s12,
                            AppSpacing.page,
                            AppSpacing.s12,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${results.length} '
                                  '${results.length == 1 ? 'result' : 'results'}',
                                  style: text.caption.copyWith(
                                    color: colors.textTertiary,
                                  ),
                                ),
                              ),
                              if (state.loading)
                                SizedBox(
                                  width: AppSize.iconSm,
                                  height: AppSize.iconSm,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: colors.textTertiary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (results.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: SearchEmptyState(
                            query: state.query,
                            filterCount: state.filters.activeCount,
                            popular: state.allResults.take(3).toList(),
                            onClearFilters: state.clearFilters,
                            onEditSearch: () =>
                                state.controller.selection = TextSelection(
                                  baseOffset: 0,
                                  extentOffset: state.controller.text.length,
                                ),
                            onOpenProduct: (p) => _open(context, p),
                          ),
                        )
                      else
                        _ResultsGrid(
                          results: results,
                          onOpen: (p) => _open(context, p),
                        ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height:
                              AppSpacing.section +
                              MediaQuery.of(context).padding.bottom,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The filter button and the chips for what is on, pinned above the results.
class _FilterRow extends StatelessWidget {
  final SearchFilters filters;
  final VoidCallback onOpenFilters;
  final void Function(SearchFacet facet, String value) onRemove;
  final VoidCallback onClearAll;

  const _FilterRow({
    required this.filters,
    required this.onOpenFilters,
    required this.onRemove,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final chips = filters.chips;

    return SizedBox(
      height: AppSize.minTap,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: AppSpacing.pageH,
        clipBehavior: Clip.none,
        children: [
          AppFilterChip(
            label: 'Filters',
            icon: Icons.tune_rounded,
            count: filters.isEmpty ? null : filters.activeCount,
            onTap: onOpenFilters,
          ),
          for (final chip in chips) ...[
            const SizedBox(width: AppSpacing.s8),
            AppFilterChip(
              label: chip.value,
              state: AppChipState.removable,
              onRemove: () => onRemove(chip.facet, chip.value),
            ),
          ],
          if (chips.length > 1) ...[
            const SizedBox(width: AppSpacing.s8),
            Center(
              child: TextAction(label: 'Clear all', onPressed: onClearAll),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResultsGrid extends StatelessWidget {
  final List<Map<String, dynamic>> results;
  final ValueChanged<Map<String, dynamic>> onOpen;

  const _ResultsGrid({required this.results, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final cols = width >= 700 ? 4 : 2;
    final tileWidth =
        (width - AppSpacing.page * 2 - AppSpacing.grid * (cols - 1)) / cols;

    return SliverPadding(
      padding: AppSpacing.pageH,
      sliver: SliverGrid.builder(
        itemCount: results.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cols,
          mainAxisSpacing: AppSpacing.grid,
          crossAxisSpacing: AppSpacing.grid,
          mainAxisExtent: ProductCard.extentFor(context, tileWidth),
        ),
        itemBuilder: (_, i) =>
            ProductCard(product: results[i], onTap: () => onOpen(results[i])),
      ),
    );
  }
}
