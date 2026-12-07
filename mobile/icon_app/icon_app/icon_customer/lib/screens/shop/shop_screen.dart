import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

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
import 'shop_view_model.dart';
import 'widgets/no_deals_banner.dart';

const _kSearchHints = [
  'Search iPhone',
  'Search Samsung',
  'Search OnePlus',
  'Search under ₹15,000',
];

enum _ShopSection {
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

/// The order the home page renders in.
///
/// The trust strip closes the page rather than opening it: warranty,
/// replacement and delivery answer a question somebody asks once they have
/// found a phone they like, so they are worth more as reassurance at the end
/// than as a band between the banners and the first thing to shop.
const _kHomeLayout = [
  _ShopSection.banners,
  _ShopSection.categories,
  _ShopSection.newPhones,
  _ShopSection.usedPhones,
  _ShopSection.refurbishedPhones,
  _ShopSection.brands,
  _ShopSection.deals,
  _ShopSection.newArrivals,
  _ShopSection.recentlyViewed,
  _ShopSection.viewAll,
  _ShopSection.trust,
];

class ShopScreen extends StatelessWidget {
  /// Classic navigation only: the segmented Store/Marketplace/Repair control
  /// that sits above the header there. Leave [onSelectSection] null in the
  /// one-bar layout, where the services are bottom-bar destinations.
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

class _ShopView extends StatelessWidget {
  final int activeSection;
  final ValueChanged<int>? onSelectSection;
  final bool showProfileAction;

  const _ShopView({
    required this.activeSection,
    required this.onSelectSection,
    required this.showProfileAction,
  });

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
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductScreen(
          productId: id as int,
          heroTag: heroScope == null ? null : 'product-image-$heroScope-$id',
        ),
      ),
    ).then((_) => vm.refreshRecentlyViewed());
  }

  void _openBanner(BuildContext context, Map<String, dynamic> b) {
    switch ('${b['action']}') {
      case 'category':
        _openList(
          context,
          categoryId: b['category_id'] as int?,
          title: '${b['headline']}',
        );
      case 'brand':
        _openList(
          context,
          brandId: b['brand_id'] as int?,
          title: '${b['headline']}',
        );
      case 'product':
        _openProduct(context, b['product_id']);
      case 'url':
        final url = Uri.tryParse('${b['url']}');
        if (url != null) launchUrl(url, mode: LaunchMode.externalApplication);
      case 'none':
        break;
      default:
        _openList(context, title: 'All phones');
    }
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
          onRefresh: vm.load,
          color: d.primary,
          backgroundColor: d.card,
          child: Consumer<ShopViewModel>(
            builder: (context, state, _) => CustomScrollView(
              slivers: [
                _header(context),
                if (state.error != null && state.home == null)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: IconErrorState(
                      error: state.error,
                      onRetry: state.load,
                    ),
                  )
                else if (state.home == null)
                  const SliverFillRemaining(
                    hasScrollBody: true,
                    child: IconSkeletonLoader(IconSkeleton.storeHome),
                  )
                else
                  ..._sections(context, state),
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
        background: d.background,
        borderColor: d.border,
        switcher: onSelectSection == null
            ? null
            : IconServiceSwitcher(
                activeIndex: activeSection,
                onSelect: onSelectSection!,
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
          onProfile: showProfileAction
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

  List<Widget> _sections(BuildContext context, ShopViewModel state) {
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

    void addPhoneTypeSection(String title, String phoneType, List<dynamic> items) {
      if (items.isEmpty) return;
      add(
        IconSectionHeader(
          title,
          actionLabel: 'View all',
          onAction: () => _openList(context, phoneType: phoneType, title: title),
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
              wishlisted: state.isWishlisted(pid),
              onWishlist: (v) => state.toggleWishlist(pid, v),
              onTap: () =>
                  _openProduct(context, pid, heroScope: scope, product: p),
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

    for (final section in _kHomeLayout) {
      switch (section) {
        case _ShopSection.banners:
          if (banners.isEmpty) break;
          add(
            IconBannerCarousel(
              banners: banners,
              onTap: (b) => _openBanner(context, b),
            ),
            gap: IconSpace.lg,
          );

        case _ShopSection.trust:
          if (usps.isEmpty) break;
          add(IconTrustIndicator(items: usps));

        case _ShopSection.categories:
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

        case _ShopSection.newPhones:
          addPhoneTypeSection('New phones', 'new', state.newPhones);

        case _ShopSection.usedPhones:
          addPhoneTypeSection('Second-hand phones', 'used', state.usedPhones);

        case _ShopSection.refurbishedPhones:
          addPhoneTypeSection(
            'Refurbished phones',
            'refurbished',
            state.refurbishedPhones,
          );

        case _ShopSection.brands:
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

        case _ShopSection.deals:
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
                    wishlisted: state.isWishlisted(pid),
                    onWishlist: (v) => state.toggleWishlist(pid, v),
                    onTap: () => _openProduct(
                      context,
                      pid,
                      heroScope: 'deals',
                      product: p,
                    ),
                  ),
                );
              },
            ),
          );

        case _ShopSection.newArrivals:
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
                  wishlisted: state.isWishlisted(pid),
                  onWishlist: (v) => state.toggleWishlist(pid, v),
                  onTap: () =>
                      _openProduct(context, pid, heroScope: 'new', product: p),
                );
              },
            ),
            gap: IconSpace.heading,
          );

        case _ShopSection.recentlyViewed:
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
                return StoreProductCard(
                  product: p,
                  showCartAction: false,
                  heroScope: 'recent',
                  wishlisted: state.isWishlisted(pid),
                  onWishlist: (v) => state.toggleWishlist(pid, v),
                  onTap: () => _openProduct(
                    context,
                    pid,
                    heroScope: 'recent',
                    product: p,
                  ),
                );
              },
            ),
            gap: IconSpace.heading,
          );

        case _ShopSection.viewAll:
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
