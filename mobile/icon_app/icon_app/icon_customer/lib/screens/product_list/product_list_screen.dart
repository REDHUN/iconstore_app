import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_empty_state.dart';
import '../../common/widgets/design/icon_merchandising.dart';
import '../../common/widgets/design/icon_navigation.dart';
import '../../common/widgets/design/icon_primitives.dart';
import '../../common/widgets/design/icon_product.dart';
import '../../common/widgets/design/icon_states.dart';
import '../../common/widgets/shimmer.dart';
import '../../common/widgets/store_product_widgets.dart';
import '../../core/design.dart';
import '../product_details/product_details_screen.dart';
import 'product_list_view_model.dart';
import 'widgets/sort_bottom_sheet.dart';

class ProductListScreen extends StatelessWidget {
  final int? categoryId;
  final String? categoryPhoneType;
  final String? phoneType;
  final int? brandId;
  final int? collectionId;
  final double? minPrice;
  final double? maxPrice;
  final String? initialSort;
  final String? title;
  final String? query;

  const ProductListScreen({
    super.key,
    this.categoryId,
    this.categoryPhoneType,
    this.phoneType,
    this.brandId,
    this.collectionId,
    this.minPrice,
    this.maxPrice,
    this.initialSort,
    this.title,
    this.query,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ProductListViewModel(
        categoryId: categoryId,
        categoryPhoneType: categoryPhoneType,
        collectionId: collectionId,
        initialPhoneType: phoneType,
        initialBrandId: brandId,
        initialMinPrice: minPrice,
        initialMaxPrice: maxPrice,
        initialSort: initialSort,
        initialQuery: query,
      )..load(reset: true),
      child: _ProductListView(title: title),
    );
  }
}

class _ProductListView extends StatelessWidget {
  final String? title;

  const _ProductListView({this.title});

  Future<void> _pickSort(BuildContext context) async {
    final vm = context.read<ProductListViewModel>();
    final choice = await showSortBottomSheet(
      context,
      options: ProductListViewModel.sortOptions,
      current: vm.sort,
    );
    if (choice != null) vm.setSort(choice);
  }

  void _openProduct(BuildContext context, Map<String, dynamic> product) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductScreen(
          productId: product['id'] as int,
          heroTag: 'product-image-list-${product['id']}',
        ),
      ),
    );
  }

  /// The whole tab, in place of this list: Back then leads to where the shopper
  /// came from, not to a page with nothing on it. The new list reads the tab
  /// for itself, as every listing does.
  void _seeAllPhones(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) => const ProductListScreen(title: 'All phones'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    final vm = context.read<ProductListViewModel>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: d.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              decoration: BoxDecoration(
                color: d.background,
                border: Border(bottom: BorderSide(color: d.border)),
              ),
              padding: EdgeInsets.fromLTRB(
                IconSpace.sm,
                MediaQuery.of(context).padding.top + IconSpace.sm,
                IconSpace.sm,
                IconSpace.md,
              ),
              child: Row(
                children: [
                  IconActionButton(
                    Icons.arrow_back_rounded,
                    tooltip: 'Back',
                    onTap: () => Navigator.maybePop(context),
                  ),
                  const SizedBox(width: IconSpace.xs),
                  Expanded(
                    child: IconSearchBar(
                      controller: vm.searchController,
                      onSubmitted: (_) => vm.load(reset: true),
                      onChanged: (_) => vm.onSearchChanged(),
                      onFilter: () => _pickSort(context),
                    ),
                  ),
                  const SizedBox(width: IconSpace.xs),
                  const CartButton(),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => vm.load(reset: true),
                color: d.primary,
                backgroundColor: d.card,
                child: Consumer<ProductListViewModel>(
                  builder: (context, state, _) => CustomScrollView(
                    controller: state.scrollController,
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(top: IconSpace.lg),
                          child: IconSectionHeader(
                            title ?? 'Store phones',
                            trailing: state.countText.isEmpty
                                ? null
                                : state.countText,
                          ),
                        ),
                      ),
                      // The condition chips and the gap above them travel
                      // together, so hiding the row leaves no space behind it.
                      if (kShowPhoneTypeChips) ...[
                        const SliverToBoxAdapter(
                          child: SizedBox(height: IconSpace.md),
                        ),
                        SliverToBoxAdapter(
                          child: IconPhoneTypeChipRow(
                            selectedType: state.phoneType,
                            onSelected: state.selectPhoneType,
                            allowedTypes: state.phoneTypes,
                          ),
                        ),
                      ],
                      if (state.brands.isNotEmpty) ...[
                        const SliverToBoxAdapter(
                          child: SizedBox(height: IconSpace.md),
                        ),
                        SliverToBoxAdapter(
                          child: IconBrandChipRow(
                            itemCount: state.brands.length + 1,
                            itemBuilder: (_, i) {
                              final b = i == 0
                                  ? null
                                  : state.brands[i - 1] as Map;
                              final id = b?['id'] as int?;
                              return IconBrandChip(
                                label: b == null ? 'All' : '${b['name']}',
                                logo: b?['image'] as String?,
                                selected: state.brandId == id,
                                onTap: () => state.selectBrand(id),
                              );
                            },
                          ),
                        ),
                      ],
                      SliverToBoxAdapter(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.only(
                              right: IconSpace.sm,
                              top: IconSpace.xs,
                            ),
                            child: TextButton.icon(
                              onPressed: () => _pickSort(context),
                              style: TextButton.styleFrom(
                                foregroundColor: d.textSecondary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: IconSpace.sm,
                                ),
                                minimumSize: const Size(0, 34),
                              ),
                              icon: const Icon(
                                Icons.swap_vert_rounded,
                                size: 18,
                              ),
                              label: Text(
                                state.sortLabel,
                                style: IconType.caption,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: IconSpace.sm),
                      ),
                      if (state.error != null && state.items.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: IconErrorState(
                            error: state.error,
                            onRetry: () => state.load(reset: true),
                          ),
                        )
                      else if (state.loading && state.items.isEmpty)
                        const SliverToBoxAdapter(
                          child: ShimmerProductGrid(
                            count: 6,
                            cardHeight: IconSize.productCard,
                          ),
                        )
                      else if (state.items.isEmpty && !state.isFiltered)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: IconEmptyState(
                            kind: EmptyStateKind.search,
                            compact: true,
                            title: 'No phones here yet.',
                            message: '',
                            actionLabel: 'See all phones',
                            // Already the whole tab: there is no more to see.
                            onAction: state.isPartOfStore
                                ? () => _seeAllPhones(context)
                                : null,
                          ),
                        )
                      else if (state.items.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: IconEmptyState(
                            kind: EmptyStateKind.search,
                            compact: true,
                            message: state.query.isEmpty
                                ? 'Nothing here yet. Try another brand or category.'
                                : 'Nothing matched “${state.query}”.',
                            actionLabel: 'Clear filters',
                            onAction: state.clearFilters,
                          ),
                        )
                      else ...[
                        IconProductGrid(
                          itemCount: state.items.length,
                          itemBuilder: (_, i) {
                            final p = Map<String, dynamic>.from(
                              state.items[i] as Map,
                            );
                            final pid = p['id'] as int;
                            return StoreProductCard(
                              product: p,
                              heroScope: 'list',
                              wishlisted: state.isWishlisted(pid),
                              onWishlist: (v) => state.toggleWishlist(pid, v),
                              onTap: () => _openProduct(context, p),
                            );
                          },
                        ),
                        if (state.loading)
                          const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.only(top: IconSpace.grid),
                              child: ShimmerProductGrid(
                                count: 2,
                                cardHeight: IconSize.productCard,
                              ),
                            ),
                          ),
                      ],
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height:
                              IconSpace.section +
                              MediaQuery.of(context).padding.bottom,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
