import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_empty_state.dart';
import '../../common/widgets/animations/animated_entrance.dart';
import '../../common/widgets/design/icon_navigation.dart';
import '../../common/widgets/design/icon_primitives.dart';
import '../../common/widgets/design/icon_product.dart';
import '../../common/widgets/design/icon_states.dart';
import '../../common/widgets/store_product_widgets.dart';
import '../../core/design.dart';
import '../product_details/product_details_screen.dart';
import 'search_view_model.dart';
import 'widgets/search_landing.dart';

/// Debounced store search screen reusing [IconProductCard].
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
    context.read<SearchViewModel>().recordProductVisit(product);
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

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final vm = context.read<SearchViewModel>();

    return Scaffold(
      backgroundColor: d.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                showBack ? IconSpace.sm : IconSpace.screen,
                IconSpace.sm,
                IconSpace.screen,
                IconSpace.md,
              ),
              child: Row(
                children: [
                  if (showBack) ...[
                    IconActionButton(
                      Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      onTap: () => Navigator.maybePop(context),
                    ),
                    const SizedBox(width: IconSpace.xs),
                  ],
                  Expanded(
                    child: IconSearchBar(
                      controller: vm.controller,
                      autofocus: showBack && initialQuery == null,
                      onChanged: vm.onChanged,
                      onSubmitted: vm.submit,
                      suggestions: const ['Search iPhone, Galaxy, OnePlus...'],
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: d.border),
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
                  if (results.isEmpty) {
                    return IconEmptyState(
                      kind: EmptyStateKind.search,
                      message:
                          'Nothing matched “${state.query}”. Try a shorter search, or a different model.',
                      actionLabel: 'Clear search',
                      onAction: state.clearSearch,
                    );
                  }

                  return CustomScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            IconSpace.screen,
                            IconSpace.md,
                            IconSpace.screen,
                            IconSpace.md,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${results.length} ${results.length == 1 ? 'result' : 'results'}',
                                  style: IconType.caption,
                                ),
                              ),
                              if (state.loading)
                                const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      IconProductGrid(
                        itemCount: results.length,
                        itemBuilder: (_, i) {
                          final p = Map<String, dynamic>.from(
                            results[i] as Map,
                          );
                          return AnimatedEntrance(
                            index: i,
                            playKey: state.controller.text,
                            child: IconProductCard(
                              product: p,
                              heroTag: 'product-image-search-${p['id']}',
                              onTap: () => _open(context, p),
                              action: StoreCartAction(product: p),
                            ),
                          );
                        },
                      ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height:
                              IconSpace.section +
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
