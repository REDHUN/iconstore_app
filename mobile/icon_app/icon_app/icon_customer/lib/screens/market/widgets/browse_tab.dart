import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import '../../../common/widgets/animations/animated_empty_state.dart';
import '../../../common/widgets/common.dart';
import '../../../common/widgets/design/header_art.dart';
import '../../../common/widgets/design/icon_navigation.dart';
import '../../../common/widgets/design/icon_states.dart';
import '../../../common/widgets/marketplace_widgets.dart';
import '../../../core/di/service_locator.dart';
import '../../../state/market_state.dart';
import '../../../state/store_header.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../account/account_screen.dart';
import '../../listing_details/listing_details_screen.dart';
import '../../location_picker/location_picker_screen.dart';
import '../../login/login_screen.dart';
import '../../post_listing/post_listing_screen.dart';
import '../../shell/widgets/market_sky.dart';
import '../market_view_model.dart';
import 'browse_map_view.dart';
import 'market_blocks.dart';
import 'market_filter_bar.dart';
import 'market_filters_sheet.dart';
import 'market_top.dart';
import 'my_ads_rail.dart';
import 'saved_searches_sheet.dart';

/// Browse tab of [MarketScreen]: the place, the search, the filters, and the
/// phones as a list or on a map.
///
/// The tabs, the title and the filters are the first rows of the list and scroll
/// away with it. Further down a white bar with the search and the filters slides
/// in at the top; see [MarketSearch] for how the two share one field.
class BrowseTab extends StatefulWidget {
  final VoidCallback onOpenChats;
  final VoidCallback onPostAd;

  /// Classic navigation only: Account is not a destination there, and the
  /// lime (+) in the market's own bar already carries posting an ad, so the
  /// second header slot goes back to Account.
  final bool showAccountAction;

  /// Store / Marketplace / Repair over the page. Null where it is opened by
  /// itself.
  final MarketTabs? tabs;

  const BrowseTab({
    super.key,
    required this.onOpenChats,
    required this.onPostAd,
    this.showAccountAction = false,
    this.tabs,
  });

  @override
  State<BrowseTab> createState() => _BrowseTabState();
}

class _BrowseTabState extends State<BrowseTab> {
  bool _mapMode = false;

  /// Whether the white bar is on show, and whether the header has gone up behind
  /// the clock.
  final _barShown = ValueNotifier(false);
  final _tabsGone = ValueNotifier(false);

  /// The one field that is typed in, and where the filter buttons were pushed to.
  /// The header and the bar each have a row of them.
  final _field = GlobalKey();
  final _focus = FocusNode();
  final _headerChips = ScrollController();
  final _barChips = ScrollController();

  late final ScrollController _scroll;
  double _tabsFoot = 0;

  @override
  void initState() {
    super.initState();
    _scroll = context.read<BrowseListingsViewModel>().scrollController
      ..addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _barShown.dispose();
    _tabsGone.dispose();
    _focus.dispose();
    _headerChips.dispose();
    _barChips.dispose();
    super.dispose();
  }

  void _onScroll() {
    // The list can also be moved while it is being laid out, when it has become
    // shorter. Nothing may be rebuilt then.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _follow();
      });
    } else {
      _follow();
    }
  }

  void _follow() {
    if (!_scroll.hasClients) return;
    final at = _scroll.offset;
    final scale = chromeScale(context);
    final shown =
        at >
        (_barShown.value ? AppMarket.barHideAt : AppMarket.barShowAt) * scale;
    if (shown != _barShown.value) {
      // Where the buttons are in one row they are in the other.
      final (from, to) = shown
          ? (_headerChips, _barChips)
          : (_barChips, _headerChips);
      if (from.hasClients && to.hasClients) {
        to.jumpTo(from.offset.clamp(0, to.position.maxScrollExtent));
      }
      _barShown.value = shown;
    }
    _tabsGone.value = at > _tabsFoot - MediaQuery.paddingOf(context).top;
  }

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

  Future<void> _pickPrice(BuildContext context) async {
    final state = context.read<BrowseListingsViewModel>();
    final none = state.minPrice == null && state.maxPrice == null;
    final at = marketPrices.indexWhere(
      (p) => state.isBudgetSelected(p.min, p.max),
    );
    final choice = await showMarketChoices(
      context,
      heading: 'Price range',
      choices: ['All prices', for (final p in marketPrices) p.name],
      // A price from the filter page is none of these.
      chosen: none
          ? 0
          : at < 0
          ? null
          : at + 1,
    );
    if (choice == null || !context.mounted) return;
    if (choice == 0) {
      state.clearPriceRange();
    } else {
      final price = marketPrices[choice - 1];
      state.toggleBudget(price.min, price.max);
    }
  }

  Future<void> _pickBrand(BuildContext context) async {
    final state = context.read<BrowseListingsViewModel>();
    if (state.brands.isEmpty) {
      await _openFilters(context);
      return;
    }
    final brands = state.brands.whereType<Map>().toList();
    final at = brands.indexWhere((b) => b['id'] == state.brandId);
    final choice = await showMarketChoices(
      context,
      heading: 'Select brand',
      choices: ['All brands', for (final b in brands) '${b['name']}'],
      chosen: state.brandId == null
          ? 0
          : at < 0
          ? null
          : at + 1,
    );
    if (choice == null || !context.mounted) return;
    if (choice == 0) {
      if (state.brandId != null) state.toggleBrand(state.brandId!);
    } else {
      final id = brands[choice - 1]['id'] as int;
      if (state.brandId != id) state.toggleBrand(id);
    }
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
    // Quietly: the buyer comes back to the same place in the list.
    await state.refresh();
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
      showMessage(context, 'Alert saved: ${created['name']}', success: true);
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

  /// The page's margins, and beside a camera in the screen's side a little more.
  EdgeInsets _side(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    return EdgeInsets.only(
      left: AppSpacing.page + inset.left,
      right: AppSpacing.page + inset.right,
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: resolve<StoreHeader>(),
    builder: (context, header, _) {
      final look = headerLookOf(header, context.colors);
      _tabsFoot = widget.tabs == null ? 0 : MarketSky.tabsFoot(context);
      return ColoredBox(
        color: MarketSky.ground(context, look),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Kept under the map, so that the way back is to the same place.
            Offstage(
              offstage: _mapMode,
              child: TickerMode(
                enabled: !_mapMode,
                child: _clock(context, look, _list(context, look)),
              ),
            ),
            if (_mapMode) _map(context, look),
          ],
        ),
      );
    },
  );

  /// The clock and the signal: dark on a light sky and on white.
  Widget _clock(BuildContext context, HeaderLook? look, Widget child) =>
      ListenableBuilder(
        listenable: Listenable.merge([_barShown, _tabsGone]),
        builder: (context, child) {
          final dark =
              MarketSky.isLight(look) ||
              widget.tabs == null ||
              _barShown.value ||
              _tabsGone.value;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value:
                (dark ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
                    .copyWith(statusBarColor: AppPalette.transparent),
            child: child!,
          );
        },
        child: child,
      );

  Widget _list(
    BuildContext context,
    HeaderLook? look,
  ) => Consumer<BrowseListingsViewModel>(
    builder: (context, state, _) {
      final market = context.watch<MarketState>();
      final side = _side(context);
      final others = state.othersItems;
      final failed = state.error != null && state.items.isEmpty;
      final waiting = state.loading && state.items.isEmpty;
      final empty = !failed && !waiting && others.isEmpty && !state.loading;
      final first = others.length < AppMarket.sellAfter
          ? others.length
          : AppMarket.sellAfter;
      final narrowed =
          state.filterCount > 0 ||
          state.searchController.text.trim().isNotEmpty;

      return Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: MarketSky(look: look, tabs: widget.tabs, scroll: _scroll),
          ),
          RefreshIndicator(
            edgeOffset: MediaQuery.paddingOf(context).top,
            onRefresh: () => state.load(reset: true),
            child: CustomScrollView(
              controller: state.scrollController,
              // A short list can be pulled to load it again too.
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(child: _header(context, look, state)),
                SliverToBoxAdapter(child: MyAdsRail(onChanged: state.refresh)),
                if (!state.failed)
                  SliverPadding(
                    padding: side.copyWith(top: AppMarket.barRowTop),
                    sliver: SliverToBoxAdapter(
                      child: MarketCountLine(
                        state: state,
                        market: market,
                        mapMode: false,
                        onMode: (map) => setState(() => _mapMode = map),
                      ),
                    ),
                  ),
                if (narrowed && !state.failed)
                  SliverPadding(
                    padding: side,
                    sliver: SliverToBoxAdapter(
                      child: MarketAlertLine(
                        onSave: () => _saveAlert(context, state),
                        onClear: state.clearAllFilters,
                      ),
                    ),
                  ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppMarket.listTop),
                ),
                if (failed)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: IconErrorState(
                      error: state.error,
                      onRetry: () => state.load(reset: true),
                    ),
                  )
                else if (waiting)
                  const SliverToBoxAdapter(child: ListingCardsLoading())
                else if (empty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _empty(context, state),
                  )
                else ...[
                  _cards(context, state, others.sublist(0, first), side),
                  if (first > 0)
                    SliverPadding(
                      padding: side.copyWith(top: AppMarket.blockGap),
                      sliver: SliverToBoxAdapter(
                        child: MarketSellCard(onPost: widget.onPostAd),
                      ),
                    ),
                  if (others.length > first)
                    _cards(
                      context,
                      state,
                      others.sublist(first),
                      side.copyWith(top: AppMarket.blockGap),
                    ),
                  if (state.loading)
                    SliverPadding(
                      padding: EdgeInsets.only(
                        top: others.length > first
                            ? AppMarket.gap
                            : AppMarket.blockGap,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: ListingCardsLoading(
                          count: AppMarket.columns(
                            MediaQuery.sizeOf(context).width - side.horizontal,
                          ),
                        ),
                      ),
                    ),
                  SliverPadding(
                    padding: side.copyWith(top: AppMarket.blockGap),
                    sliver: const SliverToBoxAdapter(child: MarketSafetyCard()),
                  ),
                ],
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppMarket.pageFoot),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: _bar(context, state, side),
          ),
        ],
      );
    },
  );

  Widget _cards(
    BuildContext context,
    BrowseListingsViewModel state,
    List<dynamic> phones,
    EdgeInsets side,
  ) => SliverPadding(
    padding: side,
    sliver: SliverLayoutBuilder(
      builder: (context, box) => SliverGrid(
        gridDelegate: listingGrid(context, box.crossAxisExtent),
        delegate: SliverChildBuilderDelegate((_, i) {
          final item = Map<String, dynamic>.from(phones[i] as Map);
          return ListingCard(
            key: ValueKey(item['id']),
            listing: item,
            onTap: () => _openListing(context, state, item['id'] as int),
          );
        }, childCount: phones.length),
      ),
    ),
  );

  Widget _header(
    BuildContext context,
    HeaderLook? look,
    BrowseListingsViewModel state,
  ) {
    final side = _side(context);
    return MarketTabRow(
      look: look,
      tabs: widget.tabs,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: side,
            child: MarketTitle(
              market: context.watch<MarketState>(),
              onPlace: () => _pickArea(context),
              onAlerts: () => _openSavedAlerts(context, state),
              onChats: widget.onOpenChats,
              last: widget.showAccountAction
                  ? (
                      glyph: AppGlyph.user,
                      name: 'Account',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AccountScreen(),
                        ),
                      ),
                    )
                  : (
                      glyph: AppGlyph.plusCircle,
                      name: 'Post an ad',
                      onTap: widget.onPostAd,
                    ),
            ),
          ),
          const SizedBox(height: AppMarket.searchTop),
          Padding(padding: side, child: _search(context, state, inBar: false)),
          if (!state.failed) ...[
            const SizedBox(height: AppMarket.chipsTop),
            MarketFilterRow(
              state: state,
              scroll: _headerChips,
              side: side,
              onPrice: () => _pickPrice(context),
              onBrand: () => _pickBrand(context),
            ),
          ],
        ],
      ),
    );
  }

  Widget _search(
    BuildContext context,
    BrowseListingsViewModel state, {
    required bool inBar,
  }) => ValueListenableBuilder(
    valueListenable: _barShown,
    builder: (context, shown, _) => MarketSearch(
      controller: state.searchController,
      filterCount: state.filterCount,
      onFilters: () => _openFilters(context),
      onFocus: _focus.requestFocus,
      field: shown == inBar
          ? MarketSearchInput(
              key: _field,
              controller: state.searchController,
              focus: _focus,
              onSubmitted: () => state.load(reset: true),
            )
          : null,
    ),
  );

  /// The white bar over a scrolled list. It is always there and waits above the
  /// screen, so that nothing has to be made while the list is moving.
  Widget _bar(
    BuildContext context,
    BrowseListingsViewModel state,
    EdgeInsets side,
  ) => ValueListenableBuilder(
    valueListenable: _barShown,
    builder: (context, shown, child) => IgnorePointer(
      ignoring: !shown,
      child: ExcludeSemantics(
        excluding: !shown,
        child: AnimatedSlide(
          offset: shown ? Offset.zero : AppMarket.barAway,
          duration: AppMotion.of(context, AppMarket.barSlide),
          curve: AppMotion.curve,
          child: child,
        ),
      ),
    ),
    child: RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.surface,
          boxShadow: context.market.cardShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: MediaQuery.paddingOf(context).top + AppMarket.barTop,
            ),
            Padding(padding: side, child: _search(context, state, inBar: true)),
            if (!state.failed) ...[
              const SizedBox(height: AppMarket.barGap),
              MarketFilterRow(
                state: state,
                scroll: _barChips,
                side: side,
                lined: true,
                onPrice: () => _pickPrice(context),
                onBrand: () => _pickBrand(context),
              ),
            ],
            const SizedBox(height: AppMarket.barFoot),
          ],
        ),
      ),
    ),
  );

  /// The map, with the top of the page over it: its rounded foot lies on the
  /// map.
  Widget _map(BuildContext context, HeaderLook? look) {
    final state = context.watch<BrowseListingsViewModel>();
    final market = context.watch<MarketState>();
    final dark = MarketSky.isLight(look) || widget.tabs == null;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
          .copyWith(statusBarColor: AppPalette.transparent),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            top:
                MarketMapPanel.footOf(context, widget.tabs) -
                AppMarket.mapPanelRadius,
            child: BrowseMapView(
              items: state.items,
              market: market,
              loading: state.loading,
              hasMore: state.hasMore,
              failed: state.error != null && state.items.isEmpty,
              onRetry: () => state.load(reset: true),
              topOverlayPadding: AppMarket.mapPanelRadius,
              onOpenListing: (item) =>
                  _openListing(context, state, item['id'] as int),
              onSearchArea: (center) => _searchMapArea(context, center),
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: MarketMapPanel(
              look: look,
              tabs: widget.tabs,
              child: Padding(
                padding: _side(context),
                child: Row(
                  children: [
                    Expanded(
                      child: MarketSearchPill(
                        filterCount: state.filterCount,
                        onFilters: () => _openFilters(context),
                        onIcon: () => _pickArea(context),
                        child: AppPressable(
                          onTap: () => _pickArea(context),
                          semanticLabel:
                              'Search in ${market.placeLabel}, change place',
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: MarketSearchHint(
                              'Search in ${market.placeLabel}',
                              least: AppMarket.mapHintLeast,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppMarket.mapPanelGap),
                    MarketViewSwitch(
                      mapMode: true,
                      tall: true,
                      onChanged: (map) => setState(() => _mapMode = map),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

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
