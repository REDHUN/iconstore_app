import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_entrance.dart';
import '../../common/widgets/design/icon_collapsing_header.dart';
import '../../common/widgets/design/icon_merchandising.dart';
import '../../common/widgets/design/icon_navigation.dart';
import '../../common/widgets/design/icon_primitives.dart';
import '../../common/widgets/design/icon_product.dart';
import '../../common/widgets/design/icon_states.dart';
import '../../common/widgets/store_product_widgets.dart';
import '../../core/colors/app_colors.dart';
import '../../core/design.dart';
import '../../state/cart_state.dart';
import '../account/account_screen.dart';
import '../cart/cart_screen.dart';
import '../notifications/notifications_screen.dart';
import '../product_details/product_details_screen.dart';
import '../product_list/product_list_screen.dart';
import '../search/search_screen.dart';
import 'models/home_layout_model.dart';
import 'shop_view_model.dart';
import 'widgets/home_navigation.dart';
import 'widgets/home_section_renderer.dart';
import 'widgets/wishlist_card.dart';
import 'widgets/no_deals_banner.dart';

/// One static placeholder. The hint used to cycle through brand names, which
/// put motion on the busiest control of the screen and meant the field read
/// differently every time someone looked at it.
const _kSearchHints = ['Search phones, brands, models'];

enum _LegacyShopSection {
  banners,
  categories,
  newPhones,
  usedPhones,
  refurbishedPhones,
  brands,
  deals,
  newArrivals,
  recentlyViewed,
  viewAll,
  trust,
}

const _kLegacyHomeLayout = [
  _LegacyShopSection.banners,
  _LegacyShopSection.categories,
  _LegacyShopSection.newPhones,
  _LegacyShopSection.usedPhones,
  _LegacyShopSection.refurbishedPhones,
  _LegacyShopSection.brands,
  _LegacyShopSection.deals,
  _LegacyShopSection.newArrivals,
  _LegacyShopSection.recentlyViewed,
  _LegacyShopSection.viewAll,
  _LegacyShopSection.trust,
];

class ShopScreen extends StatelessWidget {
  final int activeSection;
  final ValueChanged<int>? onSelectSection;
  final bool showProfileAction;

  const ShopScreen({
    super.key,
    this.activeSection = 0,
    this.onSelectSection,
    this.showProfileAction = true,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ShopViewModel()..load(),
      child: _ShopView(
        activeSection: activeSection,
        onSelectSection: onSelectSection,
        showProfileAction: showProfileAction,
      ),
    );
  }
}

class _ShopView extends StatefulWidget {
  final int activeSection;
  final ValueChanged<int>? onSelectSection;
  final bool showProfileAction;

  const _ShopView({
    required this.activeSection,
    required this.onSelectSection,
    required this.showProfileAction,
  });

  @override
  State<_ShopView> createState() => _ShopViewState();
}

class _ShopViewState extends State<_ShopView> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<ShopViewModel>().refreshIfNeeded();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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
    final vm = context.read<ShopViewModel>();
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
    ).then((_) => vm.refreshRecentlyViewed());
  }

  void _openSearch(BuildContext context, [String? query]) {
    final vm = context.read<ShopViewModel>();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SearchScreen(initialQuery: query)),
    ).then((_) => vm.refreshRecentlyViewed());
  }

  void _openProduct(
    BuildContext context,
    Object? id, {
    String? heroScope,
    Map<String, dynamic>? product,
  }) {
    if (id == null) return;
    final vm = context.read<ShopViewModel>();
    if (product != null) vm.recordProductVisit(product);
    final route = MaterialPageRoute<void>(
      builder: (_) => ProductScreen(
        productId: id as int,
        heroTag: heroScope == null ? null : 'product-image-$heroScope-$id',
      ),
    );
    Navigator.push(context, route);
    route.completed.then((_) {
      if (context.mounted) vm.refreshRecentlyViewed();
    });
  }

  void _handleNavAction(BuildContext context, NavActionModel action) {
    final vm = context.read<ShopViewModel>();
    HomeNavigator.handleAction(
      context,
      action,
      onReturn: () => vm.refreshRecentlyViewed(),
    );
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
    final d = IconDesign.of(context);
    final vm = context.read<ShopViewModel>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: d.background,
        body: RefreshIndicator(
          onRefresh: () => vm.load(forceRefresh: true),
          color: d.primary,
          backgroundColor: d.card,
          child: Consumer<ShopViewModel>(
            builder: (context, state, _) => CustomScrollView(
              slivers: [
                _header(context),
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
                else if (state.hasDynamicLayout)
                  ..._dynamicSections(context, state)
                else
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
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final d = IconDesign.of(context);
    final cartCount = context.select<CartState, int>((c) => c.count);

    return SliverPersistentHeader(
      pinned: true,
      floating: true,
      delegate: IconCollapsingHeader(
        topInset: MediaQuery.of(context).padding.top,
        // The header's rows are sized from constants; this is what lets them
        // grow with the platform text-size setting instead of being clipped.
        textScale: chromeScale(context),
        background: d.background,
        borderColor: d.border,
        switcher: widget.onSelectSection == null
            ? null
            : IconServiceSwitcher(
                activeIndex: widget.activeSection,
                onSelect: widget.onSelectSection!,
              ),
        header: IconAppHeader(
          title: 'iCON Store',
          cartCount: cartCount,
          onNotifications: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const NotificationsScreen()),
          ),
          onCart: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CartScreen()),
          ),
          onProfile: widget.showProfileAction
              ? () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AccountScreen()),
                )
              : null,
        ),
        searchBar: IconSearchBar(
          readOnly: true,
          suggestions: _kSearchHints,
          onTap: () => _openSearch(context),
          onFilter: () => _openList(context, title: 'All phones'),
        ),
      ),
    );
  }

  List<Widget> _dynamicSections(BuildContext context, ShopViewModel state) {
    final sections = state.layout!.sections;
    return [
      if (state.fromCache && state.loading)
        const SliverToBoxAdapter(
          child: LinearProgressIndicator(
            minHeight: 2,
            color: AppColors.primary,
            backgroundColor: AppColors.primarySoft,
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
                recentlyViewed: state.recentlyViewed,
                wishlist: state.wishlist,
                onProductTap: (p, scope) => _openProduct(
                  context,
                  p['id'],
                  heroScope: scope,
                  product: p,
                ),
                onAction: (action) => _handleNavAction(context, action),
                onOpenSearch: () => _openSearch(context),
                onOpenFilter: () => _openList(context, title: 'All phones'),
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
            return WishlistCard(
              wishlist: state.wishlist,
              productId: pid,
              builder: (favourited, toggle) => StoreProductCard(
                product: p,
                heroScope: scope,
                wishlisted: favourited,
                onWishlist: toggle,
                onTap: () =>
                    _openProduct(context, pid, heroScope: scope, product: p),
              ),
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
                      : iconHexColor(c['color'], AppColors.imageBackground),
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

        case _LegacyShopSection.usedPhones:
          addPhoneTypeSection('Pre-Owned phones', 'used', state.usedPhones);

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
                  child: WishlistCard(
                    wishlist: state.wishlist,
                    productId: pid,
                    builder: (favourited, toggle) => StoreProductCard(
                      product: p,
                      heroScope: 'deals',
                      wishlisted: favourited,
                      onWishlist: toggle,
                      onTap: () => _openProduct(
                        context,
                        pid,
                        heroScope: 'deals',
                        product: p,
                      ),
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
                return WishlistCard(
                  wishlist: state.wishlist,
                  productId: pid,
                  builder: (favourited, toggle) => StoreProductCard(
                    product: p,
                    heroScope: 'new',
                    wishlisted: favourited,
                    onWishlist: toggle,
                    onTap: () => _openProduct(
                      context,
                      pid,
                      heroScope: 'new',
                      product: p,
                    ),
                  ),
                );
              },
            ),
            gap: IconSpace.heading,
          );

        case _LegacyShopSection.recentlyViewed:
          if (state.recentlyViewed.isEmpty) break;
          add(
            IconSectionHeader(
              'Recently viewed',
              actionLabel: 'Clear',
              onAction: state.clearRecentlyViewed,
            ),
          );
          add(
            IconProductRail(
              itemCount: state.recentlyViewed.length,
              itemBuilder: (_, i) {
                final p = state.recentlyViewed[i];
                final pid = p['id'] as int;
                return WishlistCard(
                  wishlist: state.wishlist,
                  productId: pid,
                  builder: (favourited, toggle) => StoreProductCard(
                    product: p,
                    showCartAction: false,
                    heroScope: 'recent',
                    wishlisted: favourited,
                    onWishlist: toggle,
                    onTap: () => _openProduct(
                      context,
                      pid,
                      heroScope: 'recent',
                      product: p,
                    ),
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
