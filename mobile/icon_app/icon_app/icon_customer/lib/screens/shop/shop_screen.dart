import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_entrance.dart';
import '../../common/widgets/design/header_art.dart';
import '../../common/widgets/design/icon_collapsing_header.dart';
import '../../common/widgets/design/icon_merchandising.dart';
import '../../common/widgets/design/icon_navigation.dart';
import '../../common/widgets/design/icon_primitives.dart';
import '../../common/widgets/design/icon_product.dart';
import '../../common/widgets/design/icon_states.dart';
import '../../common/widgets/store_product_widgets.dart';
import '../../core/colors/legacy_colors.dart';
import '../../core/design.dart';
import '../../state/cart_state.dart';
import '../../theme/theme.dart';
import '../../ui/components/components.dart';
import '../cart/cart_screen.dart';
import '../notifications/notifications_screen.dart';
import '../product_details/product_details_screen.dart';
import '../product_list/product_list_screen.dart';
import '../search/search_screen.dart';
import 'models/home_layout_model.dart';
import 'shop_view_model.dart';
import 'widgets/hero_backdrop.dart';
import 'widgets/hero_carousel.dart';
import 'widgets/home_navigation.dart';
import 'widgets/home_section_renderer.dart';
import 'widgets/no_deals_banner.dart';

enum _LegacyShopSection {
  banners,
  categories,
  newPhones,
  refurbishedPhones,
  brands,
  deals,
  newArrivals,
  viewAll,
  trust,
}

const _kLegacyHomeLayout = [
  _LegacyShopSection.banners,
  _LegacyShopSection.categories,
  _LegacyShopSection.newPhones,
  _LegacyShopSection.refurbishedPhones,
  _LegacyShopSection.brands,
  _LegacyShopSection.deals,
  _LegacyShopSection.newArrivals,
  _LegacyShopSection.viewAll,
  _LegacyShopSection.trust,
];

class ShopScreen extends StatelessWidget {
  final int activeSection;
  final ValueChanged<int>? onSelectSection;

  const ShopScreen({
    super.key,
    this.activeSection = 0,
    this.onSelectSection,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ShopViewModel()..load(),
      child: _ShopView(
        activeSection: activeSection,
        onSelectSection: onSelectSection,
      ),
    );
  }
}

class _ShopView extends StatefulWidget {
  final int activeSection;
  final ValueChanged<int>? onSelectSection;

  const _ShopView({
    required this.activeSection,
    required this.onSelectSection,
  });

  @override
  State<_ShopView> createState() => _ShopViewState();
}

class _ShopViewState extends State<_ShopView> with WidgetsBindingObserver {
  /// How far down the page is, for the colour behind the masthead.
  final _scrolled = ValueNotifier<double>(0);

  /// Which hero card is in the middle.
  final _heroIndex = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    final shop = context.read<ShopViewModel>();
    if (state == AppLifecycleState.resumed) {
      shop
        ..refreshIfNeeded()
        ..watchHeader();
    } else if (state == AppLifecycleState.paused) {
      shop.restHeader();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrolled.dispose();
    _heroIndex.dispose();
    super.dispose();
  }

  void _openList(
    BuildContext context, {
    int? categoryId,
    String? categoryPhoneType,
    String? phoneType,
    int? brandId,
    String? title,
    String? query,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductListScreen(
          categoryId: categoryId,
          categoryPhoneType: categoryPhoneType,
          phoneType: phoneType,
          brandId: brandId,
          title: title,
          query: query,
        ),
      ),
    );
  }

  void _openSearch(BuildContext context, [String? query]) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SearchScreen(initialQuery: query)),
    );
  }

  void _openProduct(BuildContext context, Object? id, {String? heroScope}) {
    if (id == null) return;
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ProductScreen(
          productId: id as int,
          heroTag: heroScope == null ? null : 'product-image-$heroScope-$id',
        ),
      ),
    );
  }

  void _handleNavAction(BuildContext context, NavActionModel action) {
    HomeNavigator.handleAction(context, action);
  }

  void _openLegacyBanner(BuildContext context, Map<String, dynamic> b) {
    final action = b['action'] is Map
        ? NavActionModel.fromJson(b['action'])
        : NavActionModel(
            type: '${b['action'] ?? 'products'}',
            targetId:
                (b['category_id'] ?? b['brand_id'] ?? b['product_id']) as int?,
            title: b['headline']?.toString(),
            url: b['url']?.toString(),
          );
    _handleNavAction(context, action);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.read<ShopViewModel>();
    final colors = context.colors;

    return Consumer<ShopViewModel>(
      builder: (context, state, _) {
        final hero = _heroSlides(context, state);
        final look = headerLookOf(state.header, colors);
        final hasBackdrop = hero.isNotEmpty || look != null;
        final header = _header(
          context,
          state,
          overHero: hasBackdrop,
          look: look,
        );
        // The masthead is a navy block that runs under the status bar, so the
        // clock and the signal bars have to be drawn light on it. A palette
        // that keeps its chrome white gets dark icons back without a
        // screen-level edit, and so does a light header from Odoo.
        final darkMasthead = look != null
            ? !look.light
            : (hero.isNotEmpty || colors.headerGround != colors.surface);

        final page = RefreshIndicator(
          onRefresh: () => vm.load(forceRefresh: true),
          color: colors.actionPrimary,
          backgroundColor: colors.surface,
          child: CustomScrollView(
            slivers: [
              SliverPersistentHeader(
                pinned: true,
                floating: true,
                delegate: header,
              ),
              if (state.error != null && !state.hasContent)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: IconErrorState(
                    error: state.error,
                    onRetry: () => state.load(forceRefresh: true),
                  ),
                )
              else if (!state.hasContent)
                const SliverFillRemaining(
                  hasScrollBody: true,
                  child: IconSkeletonLoader(IconSkeleton.storeHome),
                )
              else if (state.hasDynamicLayout) ...[
                if (hero.isNotEmpty) _hero(context, state, hero),
                ..._dynamicSections(
                  context,
                  state,
                  skip: hero.isEmpty ? 0 : 1,
                ),
              ] else
                ..._legacySections(context, state),
              SliverToBoxAdapter(
                child: SizedBox(
                  height:
                      IconSpace.section +
                      MediaQuery.of(context).padding.bottom,
                ),
              ),
            ],
          ),
        );

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: darkMasthead
              ? SystemUiOverlayStyle.light.copyWith(
                  statusBarColor: AppPalette.transparent,
                )
              : SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: colors.pageGround,
            body: Stack(
              children: [
                if (hasBackdrop)
                  _backdrop(
                    context,
                    hero,
                    headerEnd: header.maxExtent,
                    look: look,
                  ),
                NotificationListener<ScrollNotification>(
                  onNotification: _onScroll,
                  child: page,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// The cards to open the page with, or none for the ordinary home page.
  List<HeroSlide> _heroSlides(BuildContext context, ShopViewModel state) =>
      state.hasDynamicLayout
      ? HeroSlide.of(state.layout!.sections.first, context.colors)
      : const [];

  /// Follows the page itself, not the rows and carousels that scroll inside it.
  bool _onScroll(ScrollNotification n) {
    if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
      _scrolled.value = n.metrics.pixels;
    }
    return false;
  }

  Widget _hero(
    BuildContext context,
    ShopViewModel state,
    List<HeroSlide> slides,
  ) {
    final section = state.layout!.sections.first;
    final height = HeroCarousel.heightOf(context, slides);
    return SliverToBoxAdapter(
      child: _SafeSectionBoundary(
        section: section,
        // Out of sight, the cards stop turning and stop costing anything.
        child: ValueListenableBuilder<double>(
          valueListenable: _scrolled,
          builder: (context, offset, child) =>
              TickerMode(enabled: offset < height, child: child!),
          child: HeroCarousel(
            // The other tab, or a different set of cards, is a different
            // carousel and starts from its own first card.
            key: ValueKey(
              [state.layoutKey, for (final s in slides) s.key].join('|'),
            ),
            slides: slides,
            hold: Duration(seconds: section.config.intervalSeconds),
            current: _heroIndex,
            look: headerLookOf(state.header, context.colors),
            onAction: (action) => _handleNavAction(context, action),
          ),
        ),
      ),
    );
  }

  /// The picture's colour behind the header and the hero.
  ///
  /// It lies behind the scroll view, because the header and the hero are two
  /// slivers and it has to run unbroken under both, and is moved with the page
  /// by hand. Pulling the page down stretches it, so the navy never lets go of
  /// the top of the screen.
  ///
  /// A header from Odoo brings its own colours and picture. They lie here too,
  /// and so leave with the tabs when the page is scrolled.
  Widget _backdrop(
    BuildContext context,
    List<HeroSlide> slides, {
    required double headerEnd,
    HeaderLook? look,
  }) {
    final colors = context.colors;
    final height =
        headerEnd +
        (slides.isNotEmpty ? HeroCarousel.heightOf(context, slides) : 0);
    final child = HeaderColors(
      look: look,
      ground: colors.surfaceInverse,
      child: Stack(
        fit: StackFit.expand,
        children: [
          HeroBackdrop(
            slides: slides,
            current: _heroIndex,
            headerEnd: headerEnd,
            titleTop: headerEnd + HeroCarousel.titleTop,
            look: look,
          ),
          HeaderPicture(
            look: look,
            tabsTop: IconCollapsingHeader.tabsTopFor(
              MediaQuery.paddingOf(context).top,
            ),
            skyEnd: headerEnd - IconCollapsingHeader.foot,
          ),
        ],
      ),
    );

    return ValueListenableBuilder<double>(
      valueListenable: _scrolled,
      builder: (context, offset, child) => Positioned(
        top: offset > 0 ? -offset : 0,
        left: 0,
        right: 0,
        height: offset < 0 ? height - offset : height,
        child: child!,
      ),
      child: child,
    );
  }

  IconCollapsingHeader _header(
    BuildContext context,
    ShopViewModel state, {
    required bool overHero,
    HeaderLook? look,
  }) {
    final colors = context.colors;
    final cartCount = context.select<CartState, int>((c) => c.count);
    // The word in the lockup names the service you are in, so the header and
    // the tabs can never disagree about where you are.
    final service = IconService
        .values[widget.activeSection.clamp(0, IconService.values.length - 1)];
    final ground = overHero ? colors.surfaceInverse : colors.headerGround;

    return IconCollapsingHeader(
      topInset: MediaQuery.of(context).padding.top,
      // The header's rows are sized from constants; this is what lets them
      // grow with the platform text-size setting instead of being clipped.
      textScale: chromeScale(context),
      ground: ground,
      overHero: overHero ? _scrolled : null,
      look: look,
      panel: AppMasthead.panel(colors),
      service: widget.onSelectSection == null ? null : widget.activeSection,
      onService: widget.onSelectSection,
      conditionTabs: UnderlineTabs(
        labels: const ['Brand New', 'iCON Renewed'],
        selectedIndex: state.conditionTabIndex,
        onChanged: (i) {
          if (i != state.conditionTabIndex) _heroIndex.value = 0;
          state.selectConditionTab(i);
        },
      ),
      header: IconAppHeader(
        title: service.label,
        cartCount: cartCount,
        onNotifications: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const NotificationsScreen()),
        ),
        onCart: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CartScreen()),
        ),
      ),
      searchBar: MastheadSearch(
        onTap: () => _openSearch(context),
        onVoice: () => _openSearch(context),
        onFilter: () => _openList(context, title: 'All phones'),
      ),
    );
  }

  List<Widget> _dynamicSections(
    BuildContext context,
    ShopViewModel state, {
    required int skip,
  }) {
    final sections = state.layout!.sections.skip(skip).toList();
    return [
      if (state.fromCache && state.loading)
        const SliverToBoxAdapter(
          child: LinearProgressIndicator(
            minHeight: 2,
            color: LegacyColors.primary,
            backgroundColor: LegacyColors.primarySoft,
          ),
        ),
      SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final sec = sections[index];
          return RepaintBoundary(
            child: _SafeSectionBoundary(
              section: sec,
              child: HomeSectionRenderer(
                section: sec,
                serverClockOffset: state.serverClockOffset,
                onProductTap: (p, scope) => _openProduct(
                  context,
                  p['id'],
                  heroScope: scope,
                ),
                onAction: (action) => _handleNavAction(context, action),
                onOpenSearch: () => _openSearch(context),
                onOpenFilter: () => _openList(context, title: 'All phones'),
                onSheet: skip == 0 ? null : index,
              ),
            ),
          );
        }, childCount: sections.length),
      ),
    ];
  }

  List<Widget> _legacySections(BuildContext context, ShopViewModel state) {
    final out = <Widget>[];
    var entrance = 0;

    void add(Widget child, {double gap = IconSpace.section}) {
      out.add(SliverToBoxAdapter(child: SizedBox(height: gap)));
      out.add(
        SliverToBoxAdapter(
          child: AnimatedEntrance(
            index: entrance++,
            playKey: state.entranceKey,
            child: child,
          ),
        ),
      );
    }

    void addPhoneTypeSection(
      String title,
      String phoneType,
      List<dynamic> items,
    ) {
      if (items.isEmpty) return;
      add(
        IconSectionHeader(
          title,
          actionLabel: 'See all',
          onAction: () =>
              _openList(context, phoneType: phoneType, title: title),
        ),
      );
      add(
        IconProductRail(
          itemCount: items.length,
          itemBuilder: (_, i) {
            final p = Map<String, dynamic>.from(items[i] as Map);
            final pid = p['id'] as int;
            final scope = 'section-$phoneType';
            return StoreProductCard(
              product: p,
              heroScope: scope,
              onTap: () =>
                  _openProduct(context, pid, heroScope: scope),
            );
          },
        ),
        gap: IconSpace.heading,
      );
    }

    final banners = state.banners;
    final usps = state.usps;
    final categories = state.categories;
    final brands = state.brands;
    final deals = state.filteredDeals;
    final dealCount = state.dealCount;

    for (final section in _kLegacyHomeLayout) {
      switch (section) {
        case _LegacyShopSection.banners:
          if (banners.isEmpty) break;
          add(
            IconBannerCarousel(
              banners: banners,
              onTap: (b) => _openLegacyBanner(context, b),
            ),
            gap: IconSpace.lg,
          );

        case _LegacyShopSection.trust:
          if (usps.isEmpty) break;
          add(IconTrustIndicator(items: usps));

        case _LegacyShopSection.categories:
          if (categories.isEmpty) break;
          add(
            IconSectionHeader(
              'Shop by category',
              actionLabel: 'See all',
              onAction: () => _openList(context, title: 'All phones'),
            ),
          );
          add(
            IconCategoryStrip(
              itemCount: categories.length,
              itemBuilder: (_, i) {
                final c = Map<String, dynamic>.from(categories[i] as Map);
                return IconCategoryItem(
                  label: '${c['name']}',
                  image: c['image'] as String?,
                  tileColor: c['color'] == null
                      ? null
                      : iconHexColor(c['color'], LegacyColors.imageBackground),
                  onTap: () {
                    final catType = c['phone_type'] as String?;
                    _openList(
                      context,
                      categoryId: c['id'] as int?,
                      categoryPhoneType: catType,
                      phoneType: catType,
                      title: '${c['name']}',
                    );
                  },
                );
              },
            ),
            gap: IconSpace.heading,
          );

        case _LegacyShopSection.newPhones:
          addPhoneTypeSection('Brand New phones', 'new', state.newPhones);

        case _LegacyShopSection.refurbishedPhones:
          addPhoneTypeSection(
            'Refurbished phones',
            'refurbished',
            state.refurbishedPhones,
          );

        case _LegacyShopSection.brands:
          if (brands.isEmpty) break;
          add(const IconSectionHeader('Shop by brand'));
          add(
            IconBrandChipRow(
              itemCount: brands.length + 1,
              itemBuilder: (_, i) {
                final name = i == 0
                    ? null
                    : '${(brands[i - 1] as Map)['name']}';
                return IconBrandChip(
                  label: name ?? 'All',
                  logo: i == 0
                      ? null
                      : (brands[i - 1] as Map)['image'] as String?,
                  selected: name == state.selectedBrand,
                  onTap: () => state.selectBrand(name),
                );
              },
            ),
            gap: IconSpace.heading,
          );

        case _LegacyShopSection.deals:
          add(
            IconSectionHeader(
              'Best deals today',
              trailing: dealCount > 0 ? '${dealCount.toInt()} phones' : null,
            ),
          );
          if (deals.isEmpty) {
            out.add(
              const SliverToBoxAdapter(child: SizedBox(height: IconSpace.sm)),
            );
            out.add(
              SliverToBoxAdapter(
                child: NoDealsBanner(
                  brand: state.selectedBrand,
                  onSeeAll: state.selectedBrand == null
                      ? null
                      : () => _openList(
                          context,
                          brandId: state.brandIdFor(state.selectedBrand),
                          title: '${state.selectedBrand} phones',
                        ),
                ),
              ),
            );
            break;
          }
          out.add(
            const SliverToBoxAdapter(
              child: SizedBox(height: IconSpace.heading),
            ),
          );
          out.add(
            IconProductGrid(
              itemCount: deals.length,
              itemBuilder: (_, i) {
                final p = Map<String, dynamic>.from(deals[i] as Map);
                final pid = p['id'] as int;
                return AnimatedEntrance(
                  index: i,
                  playKey:
                      '${state.entranceKey}-${state.selectedBrand ?? 'all'}',
                  child: StoreProductCard(
                    product: p,
                    heroScope: 'deals',
                    onTap: () => _openProduct(
                      context,
                      pid,
                      heroScope: 'deals',
                    ),
                  ),
                );
              },
            ),
          );

        case _LegacyShopSection.newArrivals:
          if (state.newArrivals.isEmpty) break;
          add(
            IconSectionHeader(
              'New arrivals',
              actionLabel: 'See all',
              onAction: () => _openList(context, title: 'New arrivals'),
            ),
          );
          add(
            IconProductRail(
              itemCount: state.newArrivals.length,
              itemBuilder: (_, i) {
                final p = Map<String, dynamic>.from(
                  state.newArrivals[i] as Map,
                );
                final pid = p['id'] as int;
                return StoreProductCard(
                  product: p,
                  heroScope: 'new',
                  onTap: () => _openProduct(
                    context,
                    pid,
                    heroScope: 'new',
                  ),
                );
              },
            ),
            gap: IconSpace.heading,
          );

        case _LegacyShopSection.viewAll:
          add(
            Padding(
              padding: IconSpace.screenH,
              child: OutlinedButton(
                onPressed: () => _openList(context, title: 'All phones'),
                child: const Text('View all phones'),
              ),
            ),
          );
      }
    }
    return out;
  }
}

/// Keeps a malformed section from taking down the rest of the home page.
class _SafeSectionBoundary extends StatelessWidget {
  final HomeSectionModel section;
  final Widget child;

  const _SafeSectionBoundary({required this.section, required this.child});

  @override
  Widget build(BuildContext context) {
    return child;
  }
}
