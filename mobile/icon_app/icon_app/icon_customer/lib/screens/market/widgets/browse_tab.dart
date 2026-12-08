import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../common/widgets/animations/animated_empty_state.dart';
import '../../../common/widgets/design/icon_merchandising.dart';
import '../../../common/widgets/design/icon_navigation.dart';
import '../../../common/widgets/design/icon_primitives.dart';
import '../../../common/widgets/marketplace_widgets.dart';
import '../../../common/widgets/shimmer.dart';
import '../../../core/colors/app_colors.dart';
import '../../../core/design.dart';
import '../../../state/market_state.dart';
import '../../account/account_screen.dart';
import '../../listing_details/listing_details_screen.dart';
import '../../location_picker/location_picker_screen.dart';
import '../../post_listing/post_listing_screen.dart';
import '../market_view_model.dart';
import 'market_filters_sheet.dart';

/// Browse tab of [MarketScreen]: location header, search/filter bar, quick chips, and grid.
class BrowseTab extends StatelessWidget {
  final VoidCallback onOpenChats;
  final VoidCallback onPostAd;

  /// Classic navigation only: Account is not a destination there, and the
  /// lime (+) in the market's own bar already carries posting an ad, so the
  /// second header slot goes back to Account.
  final bool showAccountAction;

  const BrowseTab({
    super.key,
    required this.onOpenChats,
    required this.onPostAd,
    this.showAccountAction = false,
  });

  Future<void> _pickArea(BuildContext context) async {
    final market = context.read<MarketState>();
    final choice = await pickBrowseArea(context, market);
    if (choice == null || !context.mounted) return;
    market.setPlace(choice.place, radiusKm: choice.radiusKm);
  }

  Future<void> _openFilters(BuildContext context) async {
    final vm = context.read<BrowseListingsViewModel>();
    final market = context.read<MarketState>();
    final selection = await showMarketFiltersSheet(
      context,
      initialSort: vm.sort,
      initialBrandId: vm.brandId,
      initialCondition: vm.condition,
      initialStorage: vm.storage,
      initialInspectedOnly: vm.inspectedOnly,
      initialHasBill: vm.hasBill,
      initialHasBox: vm.hasBox,
      initialMinPrice: vm.minPrice,
      initialMaxPrice: vm.maxPrice,
      brands: vm.brands,
      hasLocation: market.hasPlace,
      scopeLabel: market.scopeLabel,
    );
    if (selection == null || !context.mounted) return;
    vm.applyFilterSheet(
      sort: selection.sort,
      brandId: selection.brandId,
      condition: selection.condition,
      storage: selection.storage,
      inspectedOnly: selection.inspectedOnly,
      hasBill: selection.hasBill,
      hasBox: selection.hasBox,
      minPrice: selection.minPrice,
      maxPrice: selection.maxPrice,
    );
  }

  Future<void> _sell(BuildContext context) async {
    final vm = context.read<BrowseListingsViewModel>();
    if (await openPostListing(context)) {
      vm.load(reset: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.read<BrowseListingsViewModel>();
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () => vm.load(reset: true),
        child: Consumer<BrowseListingsViewModel>(
          builder: (context, state, _) => CustomScrollView(
            controller: state.scrollController,
            slivers: [
              SliverToBoxAdapter(child: _header(context, state)),
              SliverToBoxAdapter(child: _chips(state)),
              SliverToBoxAdapter(child: _sellBanner(context)),
              SliverToBoxAdapter(child: _listHeader(context, state)),
              if (state.error != null && state.items.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: AnimatedEmptyState(
                    kind: EmptyStateKind.serverError,
                    message: '${state.error}',
                    onAction: () => state.load(reset: true),
                  ),
                )
              else if (state.loading && state.items.isEmpty)
                const SliverToBoxAdapter(child: ShimmerMarketGrid())
              else if (!state.loading && state.items.isEmpty)
                SliverToBoxAdapter(
                  child: SizedBox(height: 320, child: _empty(context, state)),
                )
              else ...[
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: IconSpace.grid,
                          crossAxisSpacing: IconSpace.grid,
                          mainAxisExtent: ListingCard.gridExtent,
                        ),
                    delegate: SliverChildBuilderDelegate((_, i) {
                      final item = Map<String, dynamic>.from(
                        state.items[i] as Map,
                      );
                      return ListingCard(
                        listing: item,
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  ListingScreen(listingId: item['id'] as int),
                            ),
                          );
                          state.load(reset: true);
                        },
                      );
                    }, childCount: state.items.length),
                  ),
                ),
                if (state.loading)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: ShimmerProductGrid(
                        count: 2,
                        cardHeight: 288,
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                SliverToBoxAdapter(child: _safetyNote()),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, BrowseListingsViewModel state) {
    final d = IconDesign.of(context);
    final market = context.watch<MarketState>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        IconSpace.screen,
        IconSpace.md,
        IconSpace.screen,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  'Marketplace',
                  style: IconType.page.copyWith(color: d.textPrimary),
                ),
              ),
              IconActionButton(
                Icons.chat_bubble_outline_rounded,
                tooltip: 'Chats',
                badge: market.unread,
                onTap: onOpenChats,
              ),
              if (showAccountAction)
                IconActionButton(
                  Icons.person_outline_rounded,
                  tooltip: 'Account',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AccountScreen()),
                  ),
                )
              else
                // Account is a bottom-bar destination in the one-bar layout,
                // so this slot takes the action the centre (+) used to carry.
                IconActionButton(
                  Icons.add_circle_outline_rounded,
                  tooltip: 'Post an ad',
                  onTap: onPostAd,
                ),
            ],
          ),
          InkWell(
            borderRadius: BorderRadius.circular(IconRadius.sm),
            onTap: () => _pickArea(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (market.locating)
                    SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: d.primary,
                      ),
                    )
                  else
                    Icon(Icons.place_outlined, size: 15, color: d.primary),
                  const SizedBox(width: 4),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 160),
                    child: Text(
                      market.placeLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: IconType.label.copyWith(
                        fontSize: 13,
                        color: d.textPrimary,
                      ),
                    ),
                  ),
                  if (market.hasPlace)
                    Text(
                      ' · ${MarketState.radiusText(market.radiusKm)}',
                      style: IconType.caption.copyWith(
                        fontSize: 12.5,
                        color: d.textSecondary,
                      ),
                    ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: d.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: IconSpace.lg),
          IconSearchBar(
            controller: state.searchController,
            suggestions: const ['Search used phones in your city'],
            onSubmitted: (_) => state.load(reset: true),
            onFilter: () => _openFilters(context),
            filterCount: state.filterCount,
          ),
        ],
      ),
    );
  }

  Widget _chips(BrowseListingsViewModel state) {
    final chips = <Widget>[
      IconBrandChip(
        label: 'All',
        selected: !state.hasChipNarrowing,
        onTap: state.clearChipNarrowing,
      ),
      for (final b in state.brands)
        IconBrandChip(
          label: '${b['name']}',
          selected: state.brandId == b['id'],
          onTap: () => state.toggleBrand(b['id'] as int),
        ),
      for (final e in kMarketplaceConditions.entries)
        IconBrandChip(
          label: e.value.$1,
          selected: state.condition == e.key,
          onTap: () => state.toggleCondition(e.key),
        ),
      IconBrandChip(
        label: 'iCON inspected',
        selected: state.inspectedOnly,
        onTap: state.toggleInspected,
      ),
      IconBrandChip(
        label: 'With bill',
        selected: state.hasBill,
        onTap: state.toggleHasBill,
      ),
      IconBrandChip(
        label: 'With box',
        selected: state.hasBox,
        onTap: state.toggleHasBox,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.only(top: IconSpace.lg),
      child: SizedBox(
        height: IconBrandChip.height,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: IconSpace.screenH,
          clipBehavior: Clip.none,
          itemCount: chips.length,
          separatorBuilder: (_, _) => const SizedBox(width: IconSpace.sm),
          itemBuilder: (_, i) => chips[i],
        ),
      ),
    );
  }

  Widget _sellBanner(BuildContext context) {
    final d = IconDesign.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        IconSpace.screen,
        IconSpace.xl,
        IconSpace.screen,
        0,
      ),
      child: IconPressable(
        child: Material(
          color: AppColors.transparent,
          borderRadius: BorderRadius.circular(IconRadius.xl),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [d.primary, AppColors.primaryDeep],
              ),
              borderRadius: BorderRadius.circular(IconRadius.xl),
              border: Border.all(color: AppColors.primarySoftDark),
            ),
            child: InkWell(
              onTap: () => _sell(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 15,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoftDark,
                        borderRadius: BorderRadius.circular(IconRadius.md),
                      ),
                      child: Icon(
                        Icons.sell_outlined,
                        size: 18,
                        color: d.accent,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Selling your phone?',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'List free & chat with buyers',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.mutedOnDark,
                              fontSize: 12,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: d.accent,
                        borderRadius: BorderRadius.circular(IconRadius.pill),
                      ),
                      child: Text(
                        'Post ad',
                        style: TextStyle(
                          color: d.primary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _listHeader(BuildContext context, BrowseListingsViewModel state) {
    final d = IconDesign.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        IconSpace.screen,
        IconSpace.section,
        IconSpace.screen,
        IconSpace.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Fresh listings',
              style: IconType.section.copyWith(color: d.textPrimary),
            ),
          ),
          PopupMenuButton<String>(
            initialValue: state.sort,
            tooltip: 'Sort',
            position: PopupMenuPosition.under,
            onSelected: state.setSort,
            itemBuilder: (_) => [
              if (context.read<MarketState>().hasPlace)
                for (final e in BrowseListingsViewModel.nearestSort.entries)
                  PopupMenuItem(value: e.key, child: Text(e.value)),
              for (final e in BrowseListingsViewModel.baseSorts.entries)
                PopupMenuItem(value: e.key, child: Text(e.value)),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: d.card,
                borderRadius: BorderRadius.circular(IconRadius.pill),
                border: Border.all(color: d.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.swap_vert_rounded, size: 15, color: d.primary),
                  const SizedBox(width: 5),
                  Text(
                    state.sortLabel,
                    style: IconType.badge.copyWith(
                      fontSize: 12.5,
                      color: d.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: d.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _safetyNote() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warningSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.22)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, size: 18, color: AppColors.warning),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Buy safely',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.warning,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Meet in a public place, check the phone before paying, and never pay in advance.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: AppColors.warning,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _empty(BuildContext context, BrowseListingsViewModel state) {
    return state.hasAnyFilter
        ? AnimatedEmptyState(
            kind: EmptyStateKind.search,
            title: 'No phones match your search',
            message: 'Try a wider area, fewer filters, or another town nearby.',
            actionLabel: 'Clear filters',
            onAction: state.clearAllFilters,
          )
        : AnimatedEmptyState(
            kind: EmptyStateKind.noNearby,
            title: 'No phones listed yet',
            message: 'Be the first to sell your phone here. Posting is free.',
            actionLabel: 'Post an ad',
            onAction: () => _sell(context),
          );
  }
}
