import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/design/icon_merchandising.dart';
import '../../common/widgets/design/icon_states.dart';
import '../../theme/theme.dart';
import '../product_details/product_details_screen.dart';
import '../shell/widgets/light_empty.dart';
import '../shell/widgets/sky_sheet_page.dart';
import 'product_list_view_model.dart';
import 'widgets/phones_brands.dart';
import 'widgets/phones_grid.dart';
import 'widgets/phones_sheets.dart';
import 'widgets/phones_top.dart';

/// The phones of the shop: all of them, or the ones of a brand, a category, a
/// collection, a budget or a condition.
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

  /// A keyboard that is open would come back when the sheet is gone.
  void _leaveSearch() => FocusManager.instance.primaryFocus?.unfocus();

  Future<void> _pickSort(BuildContext context) async {
    final vm = context.read<ProductListViewModel>();
    _leaveSearch();
    final choice = await showPhonesSort(
      context,
      options: ProductListViewModel.sortOptions,
      current: vm.sort,
    );
    if (choice != null) vm.setSort(choice);
  }

  Future<void> _pickFilters(BuildContext context) async {
    final vm = context.read<ProductListViewModel>();
    _leaveSearch();
    final choice = await showPhonesFilters(
      context,
      current: vm.budget,
      total: vm.total,
      countWith: vm.countWith,
    );
    if (choice != null) vm.setBudget(choice.budget);
  }

  void _openProduct(BuildContext context, Map<String, dynamic> product) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductScreen(
          productId: product['id'] as int,
          heroTag: PhonesGrid.heroOf(product),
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
    final vm = context.watch<ProductListViewModel>();
    // On its side, and over a keyboard on a small phone, there is only room for
    // the search: the title goes on the page and is scrolled away with it.
    final low =
        MediaQuery.sizeOf(context).height -
            MediaQuery.viewInsetsOf(context).bottom <
        AppRepair.lowScreen;

    PhonesHeading heading(SkyInk? ink) => PhonesHeading(
      title: vm.titleFor(title),
      count: vm.countText,
      sort: vm.failed ? null : vm.sortLabel,
      onSort: () => _pickSort(context),
      ink: ink,
    );

    return SkySheetPage(
      backGap: AppPhones.backGap,
      besideEnd: AppPhones.bagSide,
      foot: low ? AppPhones.barFoot : 0,
      title: (_, _) => PhonesSearch(
        controller: vm.searchController,
        onChanged: vm.onSearchChanged,
        onSubmitted: () => vm.load(reset: true),
        onFilters: () => _pickFilters(context),
        filters: vm.budget == null ? 0 : 1,
      ),
      beside: (_, _) => const PhonesBag(),
      below: low
          ? null
          : (_, ink) => Padding(
              padding: const EdgeInsets.fromLTRB(
                AppPhones.titleSide,
                AppPhones.titleTop,
                AppPhones.titleSide,
                0,
              ),
              child: heading(ink),
            ),
      child: RefreshIndicator(
        onRefresh: () => vm.load(reset: true),
        color: context.colors.mainInk,
        backgroundColor: context.colors.surface,
        child: LayoutBuilder(
          builder: (context, box) => CustomScrollView(
            controller: vm.scrollController,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: _page(
              context,
              vm,
              box.maxWidth,
              low ? heading(null) : null,
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _page(
    BuildContext context,
    ProductListViewModel vm,
    double width,
    PhonesHeading? heading,
  ) {
    final sides = SkySheetPage.sides(context);
    final foot = SizedBox(
      height: AppPhones.pageFoot + MediaQuery.paddingOf(context).bottom,
    );
    // Grey ones until the first answer; then only a shop that has brands.
    final waiting = !vm.answered && vm.error == null;
    final brands = waiting || vm.brands.isNotEmpty;

    return [
      if (heading != null)
        SliverPadding(
          padding: sides.copyWith(top: AppPhones.titleTopPage),
          sliver: SliverToBoxAdapter(child: heading),
        ),
      // The condition chips and the gap above them travel together, so hiding
      // the row leaves no space behind it.
      if (kShowPhoneTypeChips)
        SliverPadding(
          padding: const EdgeInsets.only(top: AppPhones.pillTop),
          sliver: SliverToBoxAdapter(
            child: IconPhoneTypeChipRow(
              selectedType: vm.phoneType,
              onSelected: vm.selectPhoneType,
              allowedTypes: vm.phoneTypes,
            ),
          ),
        ),
      if (brands)
        SliverPadding(
          padding: EdgeInsets.only(
            top: heading == null ? AppPhones.pageTop : AppPhones.titleFootPage,
          ),
          sliver: SliverToBoxAdapter(
            child: PhonesBrands(
              brands: waiting ? null : vm.brands,
              chosen: vm.brandId,
              sides: sides,
              onChosen: vm.selectBrand,
            ),
          ),
        ),
      if (vm.budget case final budget?)
        SliverPadding(
          padding: sides.copyWith(top: AppPhones.pillTop),
          sliver: SliverToBoxAdapter(
            child: Align(
              alignment: Alignment.centerLeft,
              child: PhonesBudgetPill(
                budget: budget,
                onTap: () => vm.setBudget(null),
              ),
            ),
          ),
        ),
      if (vm.error != null && vm.items.isEmpty)
        SliverFillRemaining(
          hasScrollBody: false,
          child: IconErrorState(
            error: vm.error,
            onRetry: () => vm.load(reset: true),
          ),
        )
      else if (vm.items.isEmpty && !vm.loading)
        SliverPadding(
          padding: sides.copyWith(top: AppPhones.emptyTop),
          sliver: SliverToBoxAdapter(child: _empty(context, vm)),
        )
      else
        SliverPadding(
          padding: sides.copyWith(
            top: vm.budget != null
                ? AppPhones.pillFoot
                : brands
                ? AppPhones.gridTop
                : AppPhones.pageTop,
          ),
          sliver: PhonesGrid(
            phones: vm.items,
            loading: vm.loading,
            brands: vm.items.isEmpty ? vm.brandId == null : vm.severalBrands,
            width: width - sides.horizontal,
            onTap: (phone) => _openProduct(context, phone),
          ),
        ),
      SliverToBoxAdapter(child: foot),
    ];
  }

  Widget _empty(BuildContext context, ProductListViewModel vm) {
    const picture = AppPhones.empty;
    if (!vm.isFiltered) {
      return LightEmptyBody(
        picture: picture,
        pictureHeight: AppPhones.emptyHeight,
        title: 'No phones here yet.',
        action: 'See all phones',
        // Already the whole tab: there is no more to see.
        onAction: vm.isPartOfStore ? () => _seeAllPhones(context) : null,
      );
    }
    return LightEmptyBody(
      picture: picture,
      pictureHeight: AppPhones.emptyHeight,
      title: 'No matches',
      line: vm.query.isEmpty
          ? 'Nothing here yet. Try another brand or category.'
          : 'Nothing matched “${vm.query}”.',
      action: 'Clear filters',
      onAction: vm.clearFilters,
    );
  }
}
