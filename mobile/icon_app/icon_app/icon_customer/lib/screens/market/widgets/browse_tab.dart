import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import '../../../common/widgets/animations/animated_empty_state.dart';
import '../../../common/widgets/common.dart';
import '../../../common/widgets/design/icon_merchandising.dart';
import '../../../common/widgets/design/icon_navigation.dart';
import '../../../common/widgets/design/icon_primitives.dart';
import '../../../common/widgets/marketplace_widgets.dart';
import '../../../common/widgets/shimmer.dart';
import '../../../core/colors/legacy_colors.dart';
import '../../../core/design.dart';
import '../../../state/market_state.dart';
import '../../account/account_screen.dart';
import '../../listing_details/listing_details_screen.dart';
import '../../location_picker/location_picker_screen.dart';
import '../../login/login_screen.dart';
import '../../post_listing/post_listing_screen.dart';
import '../market_view_model.dart';
import 'browse_map_view.dart';
import 'my_ads_rail.dart';
import 'market_filters_sheet.dart';
import 'saved_searches_sheet.dart';
import '../../../theme/app_spacing.dart';

/// Browse tab of [MarketScreen]: location header, search/filter bar, quick chips, and grid/map.
class BrowseTab extends StatefulWidget {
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

  @override
  State<BrowseTab> createState() => _BrowseTabState();
}

class _BrowseTabState extends State<BrowseTab> {
  bool _mapMode = false;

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

  Future<void> _openListing(
    BuildContext context,
    BrowseListingsViewModel state,
    int listingId,
  ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ListingScreen(listingId: listingId)),
    );
    state.load(reset: true);
  }

  Future<void> _searchMapArea(BuildContext context, LatLng center) async {
    final market = context.read<MarketState>();
    await market.setPlace(
      MarketPlace(
        lat: center.latitude,
        lng: center.longitude,
        name: 'Map area',
      ),
    );
  }

  Future<void> _saveAlert(
    BuildContext context,
    BrowseListingsViewModel state,
  ) async {
    if (!await ensureLoggedIn(context) || !context.mounted) return;
    try {
      final created = await state.saveCurrentSearch();
      if (!context.mounted) return;
      showMessage(context, 'Alert saved: ${created['name']}');
    } catch (e) {
      if (!context.mounted) return;
      showMessage(context, e);
    }
  }

  Future<void> _openSavedAlerts(
    BuildContext context,
    BrowseListingsViewModel state,
  ) async {
    if (!await ensureLoggedIn(context) || !context.mounted) return;
    await showSavedSearchesSheet(context, state);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.read<BrowseListingsViewModel>();
    final market = context.watch<MarketState>();
    return SafeArea(
      top: !_mapMode,
      bottom: false,
      child: Consumer<BrowseListingsViewModel>(
        builder: (context, state, _) {
          if (_mapMode) {
            final topPad = MediaQuery.paddingOf(context).top;
            return Stack(
              children: [
                Positioned.fill(
                  child: BrowseMapView(
                    items: state.items,
                    market: market,
                    loading: state.loading,
                    topOverlayPadding: topPad + 58,
                    onOpenListing: (item) =>
                        _openListing(context, state, item['id'] as int),
                    onSearchArea: (center) => _searchMapArea(context, center),
                  ),
                ),
                Positioned(
                  top: topPad + 10,
                  left: 14,
                  right: 14,
                  child: Row(
                    children: [
                      _ViewModeToggle(
                        mapMode: true,
                        elevated: true,
                        onChanged: (map) => setState(() => _mapMode = map),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Material(
                          color: LegacyColors.white,
                          elevation: 3,
                          shadowColor: LegacyColors.shadowSubtle,
                          borderRadius: BorderRadius.circular(IconRadius.pill),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(
                              IconRadius.pill,
                            ),
                            onTap: () => _pickArea(context),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.search_rounded,
                                    size: 17,
                                    color: LegacyColors.textSecondary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      market.hasPlace
                                          ? 'Search in ${market.placeLabel}'
                                          : 'Search in All India',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: LegacyColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Material(
                        color: LegacyColors.white,
                        elevation: 3,
                        shadowColor: LegacyColors.shadowSubtle,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => _openFilters(context),
                          child: SizedBox(
                            width: 40,
                            height: 40,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                const Icon(
                                  Icons.tune_rounded,
                                  size: 19,
                                  color: LegacyColors.primary,
                                ),
                                if (state.filterCount > 0)
                                  Positioned(
                                    top: 7,
                                    right: 7,
                                    child: Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: LegacyColors.primary,
                                        shape: BoxShape.circle,
                                      ),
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
              ],
            );
          }

          return RefreshIndicator(
            onRefresh: () => vm.load(reset: true),
            child: CustomScrollView(
              controller: state.scrollController,
              slivers: [
                SliverToBoxAdapter(child: _header(context, state)),
                SliverToBoxAdapter(child: _chips(context, state)),
                SliverToBoxAdapter(child: _activeFiltersBar(context, state)),
                SliverToBoxAdapter(
                  child: MyAdsRail(onChanged: () => state.load(reset: true)),
                ),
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
                else if (!state.loading && state.othersItems.isEmpty)
                  SliverToBoxAdapter(
                    child: SizedBox(height: 320, child: _empty(context, state)),
                  )
                else ...[
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.page,
                    ),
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
                          state.othersItems[i] as Map,
                        );
                        return ListingCard(
                          listing: item,
                          onTap: () =>
                              _openListing(context, state, item['id'] as int),
                        );
                      }, childCount: state.othersItems.length),
                    ),
                  ),
                  if (state.loading)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          12,
                          AppSpacing.page,
                          0,
                        ),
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
          );
        },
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(IconRadius.sm),
                      onTap: () => _pickArea(context),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (market.locating)
                              SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: d.primary,
                                ),
                              )
                            else
                              Icon(
                                Icons.place_outlined,
                                size: 14,
                                color: d.textPrimary,
                              ),
                            const SizedBox(width: 4),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 160),
                              child: Text(
                                market.placeLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: IconType.label.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: d.textPrimary,
                                ),
                              ),
                            ),
                            if (market.hasPlace)
                              Text(
                                ' · ${MarketState.radiusText(market.radiusKm)}',
                                style: IconType.caption.copyWith(
                                  fontSize: 12,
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
                    const SizedBox(height: 2),
                    Text(
                      'Marketplace',
                      style: IconType.page.copyWith(color: d.textPrimary),
                    ),
                  ],
                ),
              ),
              IconActionButton(
                Icons.notifications_none_rounded,
                tooltip: 'Saved alerts',
                onTap: () => _openSavedAlerts(context, state),
              ),
              IconActionButton(
                Icons.chat_bubble_outline_rounded,
                tooltip: 'Chats',
                badge: market.unread,
                onTap: widget.onOpenChats,
              ),
              if (widget.showAccountAction)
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
                  onTap: widget.onPostAd,
                ),
            ],
          ),
          const SizedBox(height: IconSpace.md),
          IconSearchBar(
            controller: state.searchController,
            suggestions: const ['Search iPhone 15, Galaxy S24...'],
            onSubmitted: (_) => state.load(reset: true),
          ),
        ],
      ),
    );
  }

  String _priceChipLabel(BrowseListingsViewModel state) {
    final min = state.minPrice;
    final max = state.maxPrice;
    if (min == null && max == null) return 'Price';
    if (min == null && max == 15000) return 'Under ₹15k';
    if (min == 15000 && max == 30000) return '₹15k–₹30k';
    if (min == 30000 && max == null) return '₹30k+';
    if (min != null && max != null) return '₹${min ~/ 1000}k–₹${max ~/ 1000}k';
    if (min != null) return '₹${min ~/ 1000}k+';
    return 'Under ₹${max! ~/ 1000}k';
  }

  String _brandChipLabel(BrowseListingsViewModel state) {
    if (state.brandId == null) return 'Brand';
    final brand = state.brands.cast<Map?>().firstWhere(
      (b) => b?['id'] == state.brandId,
      orElse: () => null,
    );
    return brand != null ? '${brand['name']}' : 'Brand';
  }

  Future<void> _pickPrice(
    BuildContext context,
    BrowseListingsViewModel state,
  ) async {
    final options = <(String, int?, int?)>[
      ('All prices', null, null),
      ('Under ₹15,000', null, 15000),
      ('₹15,000 – ₹30,000', 15000, 30000),
      ('₹30,000+', 30000, null),
    ];
    final choice = await showModalBottomSheet<(int?, int?)>(
      context: context,
      backgroundColor: LegacyColors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            0,
            AppSpacing.page,
            16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 0, 4, 10),
                child: Text(
                  'Price range',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: LegacyColors.textPrimary,
                  ),
                ),
              ),
              for (final opt in options)
                ListTile(
                  title: Text(
                    opt.$1,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: state.minPrice == opt.$2 && state.maxPrice == opt.$3
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: LegacyColors.primary,
                        )
                      : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () => Navigator.pop(c, (opt.$2, opt.$3)),
                ),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    if (choice.$1 == null && choice.$2 == null) {
      state.clearPriceRange();
    } else {
      state.toggleBudget(choice.$1, choice.$2);
    }
  }

  Future<void> _pickBrand(
    BuildContext context,
    BrowseListingsViewModel state,
  ) async {
    if (state.brands.isEmpty) {
      await _openFilters(context);
      return;
    }
    final choice = await showModalBottomSheet<int?>(
      context: context,
      backgroundColor: LegacyColors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            0,
            AppSpacing.page,
            16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 0, 4, 10),
                child: Text(
                  'Select brand',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: LegacyColors.textPrimary,
                  ),
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    ListTile(
                      title: const Text(
                        'All brands',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: state.brandId == null
                          ? const Icon(
                              Icons.check_circle_rounded,
                              color: LegacyColors.primary,
                            )
                          : null,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      onTap: () => Navigator.pop(c, -1),
                    ),
                    for (final b in state.brands)
                      ListTile(
                        title: Text(
                          '${b['name']}',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        trailing: state.brandId == b['id']
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: LegacyColors.primary,
                              )
                            : null,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        onTap: () => Navigator.pop(c, b['id'] as int),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    if (choice == -1) {
      if (state.brandId != null) state.toggleBrand(state.brandId!);
    } else if (state.brandId != choice) {
      state.toggleBrand(choice);
    }
  }

  Widget _chips(BuildContext context, BrowseListingsViewModel state) {
    final priceActive = state.minPrice != null || state.maxPrice != null;
    final brandActive = state.brandId != null;
    final billBoxActive = state.hasBill && state.hasBox;

    final chips = <Widget>[
      _FilterIconPill(
        count: state.filterCount,
        onTap: () => _openFilters(context),
      ),
      _DropdownFilterChip(
        label: _priceChipLabel(state),
        selected: priceActive,
        onTap: () => _pickPrice(context, state),
      ),
      _DropdownFilterChip(
        label: _brandChipLabel(state),
        selected: brandActive,
        onTap: () => _pickBrand(context, state),
      ),
      _IconToggleChip(
        icon: Icons.inventory_2_outlined,
        label: 'Bill + Box',
        selected: billBoxActive,
        onTap: () {
          if (billBoxActive) {
            state.toggleHasBill();
            state.toggleHasBox();
          } else {
            if (!state.hasBill) state.toggleHasBill();
            if (!state.hasBox) state.toggleHasBox();
          }
        },
      ),
      IconBrandChip(
        label: 'iCON inspected',
        selected: state.inspectedOnly,
        onTap: state.toggleInspected,
      ),
      for (final e in kMarketplaceConditions.entries)
        IconBrandChip(
          label: e.value.$1,
          selected: state.condition == e.key,
          onTap: () => state.toggleCondition(e.key),
        ),
    ];

    return Padding(
      padding: const EdgeInsets.only(top: IconSpace.md),
      child: SizedBox(
        height: 36,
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

  Widget _activeFiltersBar(
    BuildContext context,
    BrowseListingsViewModel state,
  ) {
    final hasQuery = state.searchController.text.trim().isNotEmpty;
    if (state.filterCount == 0 && !hasQuery) return const SizedBox.shrink();
    final d = IconDesign.of(context);
    final pills = <Widget>[];

    void addPill(String label, VoidCallback onRemove) {
      pills.add(
        Material(
          color: LegacyColors.primarySoft,
          borderRadius: BorderRadius.circular(IconRadius.pill),
          child: InkWell(
            borderRadius: BorderRadius.circular(IconRadius.pill),
            onTap: onRemove,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: d.primary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.close_rounded, size: 14, color: d.primary),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (state.minPrice != null || state.maxPrice != null) {
      final min = state.minPrice;
      final max = state.maxPrice;
      final label = min != null && max != null
          ? '₹$min – ₹$max'
          : min != null
          ? '₹$min+'
          : 'Under ₹$max';
      addPill(label, state.clearPriceRange);
    }
    if (state.brandId != null) {
      final brand = state.brands.cast<Map?>().firstWhere(
        (b) => b?['id'] == state.brandId,
        orElse: () => null,
      );
      if (brand != null) {
        addPill('${brand['name']}', () => state.toggleBrand(state.brandId!));
      }
    }
    if (state.condition != null) {
      final cond = kMarketplaceConditions[state.condition];
      addPill(
        cond?.$1 ?? state.condition!,
        () => state.toggleCondition(state.condition!),
      );
    }
    if (state.storage != null) {
      addPill(state.storage!, state.clearStorage);
    }
    if (state.inspectedOnly) {
      addPill('iCON inspected', state.toggleInspected);
    }
    if (state.hasBill) {
      addPill('With bill', state.toggleHasBill);
    }
    if (state.hasBox) {
      addPill('With box', state.toggleHasBox);
    }
    if (state.sort != 'newest') {
      addPill(state.sortLabel, () => state.setSort('newest'));
    }

    if (pills.isEmpty && !hasQuery) return const SizedBox.shrink();

    pills.add(
      Material(
        color: LegacyColors.accentSoft,
        borderRadius: BorderRadius.circular(IconRadius.pill),
        child: InkWell(
          borderRadius: BorderRadius.circular(IconRadius.pill),
          onTap: () => _saveAlert(context, state),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  size: 14,
                  color: d.primary,
                ),
                const SizedBox(width: 4),
                Text(
                  'Save alert',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: d.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    pills.add(
      TextButton(
        onPressed: state.clearAllFilters,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(
          'Clear all',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: d.textSecondary,
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        IconSpace.screen,
        IconSpace.md,
        IconSpace.screen,
        0,
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: pills,
      ),
    );
  }

  Widget _listHeader(BuildContext context, BrowseListingsViewModel state) {
    final d = IconDesign.of(context);
    final market = context.watch<MarketState>();
    // Counts what the grid under this header actually shows: your own ads are
    // in their own section above it, not in the grid.
    final count = state.othersItems.length;
    final countText = state.loading && count == 0
        ? 'Finding phones'
        : '$count ${count == 1 ? 'phone' : 'phones'}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        IconSpace.screen,
        IconSpace.lg,
        IconSpace.screen,
        IconSpace.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: RichText(
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              text: TextSpan(
                style: IconType.body.copyWith(
                  fontSize: 13.5,
                  color: d.textSecondary,
                ),
                children: [
                  TextSpan(
                    text: countText,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: d.textPrimary,
                    ),
                  ),
                  TextSpan(text: ' in ${market.placeLabel}'),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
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
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.swap_vert_rounded, size: 16, color: d.textPrimary),
                  const SizedBox(width: 4),
                  Text(
                    state.sort == 'newest' ? 'Newest' : state.sortLabel,
                    style: IconType.badge.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: d.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          _ViewModeToggle(
            mapMode: _mapMode,
            onChanged: (map) => setState(() => _mapMode = map),
          ),
        ],
      ),
    );
  }

  Widget _safetyNote() => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.page, 18, AppSpacing.page, 8),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LegacyColors.warningSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LegacyColors.warning.withValues(alpha: 0.22)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: LegacyColors.warning,
          ),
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
                    color: LegacyColors.warning,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Meet in a public place, check the phone before paying, and never pay in advance.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: LegacyColors.warning,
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

class _FilterIconPill extends StatelessWidget {
  final int count;
  final VoidCallback onTap;

  const _FilterIconPill({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: LegacyColors.primary,
      borderRadius: BorderRadius.circular(IconRadius.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(IconRadius.pill),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.filter_list_rounded,
                size: 18,
                color: LegacyColors.white,
              ),
              if (count > 0) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: LegacyColors.accent,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: LegacyColors.onAccent,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DropdownFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DropdownFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? LegacyColors.primarySoft : LegacyColors.white,
      borderRadius: BorderRadius.circular(IconRadius.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(IconRadius.pill),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(IconRadius.pill),
            border: Border.all(
              color: selected ? LegacyColors.primary : LegacyColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? LegacyColors.primary
                      : LegacyColors.textPrimary,
                ),
              ),
              const SizedBox(width: 3),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: selected
                    ? LegacyColors.primary
                    : LegacyColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconToggleChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _IconToggleChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? LegacyColors.primary : LegacyColors.white,
      borderRadius: BorderRadius.circular(IconRadius.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(IconRadius.pill),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(IconRadius.pill),
            border: Border.all(
              color: selected ? LegacyColors.primary : LegacyColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected ? LegacyColors.white : LegacyColors.textPrimary,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? LegacyColors.white
                      : LegacyColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ViewModeToggle extends StatelessWidget {
  final bool mapMode;
  final bool elevated;
  final ValueChanged<bool> onChanged;

  const _ViewModeToggle({
    required this.mapMode,
    this.elevated = false,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: elevated ? LegacyColors.white : LegacyColors.fill,
        borderRadius: BorderRadius.circular(IconRadius.md),
        border: Border.all(color: LegacyColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _segment(
            icon: Icons.grid_view_rounded,
            selected: !mapMode,
            activeFill: LegacyColors.white,
            activeIconColor: LegacyColors.textPrimary,
            onTap: () => onChanged(false),
          ),
          const SizedBox(width: 2),
          _segment(
            icon: Icons.map_outlined,
            selected: mapMode,
            activeFill: LegacyColors.primary,
            activeIconColor: LegacyColors.white,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
    if (!elevated) return content;
    return Material(
      color: LegacyColors.transparent,
      elevation: 3,
      shadowColor: LegacyColors.shadowSubtle,
      borderRadius: BorderRadius.circular(IconRadius.md),
      child: content,
    );
  }

  Widget _segment({
    required IconData icon,
    required bool selected,
    required Color activeFill,
    required Color activeIconColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(IconRadius.sm),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? activeFill : LegacyColors.transparent,
          borderRadius: BorderRadius.circular(IconRadius.sm),
          boxShadow: selected && activeFill == LegacyColors.white
              ? const [
                  BoxShadow(
                    color: LegacyColors.shadowSubtle,
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Icon(
          icon,
          size: 16,
          color: selected ? activeIconColor : LegacyColors.textSecondary,
        ),
      ),
    );
  }
}
