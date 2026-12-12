import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_favourite_button.dart';
import '../../common/widgets/common.dart';
import '../../common/widgets/design/icon_primitives.dart';
import '../../common/widgets/design/icon_states.dart';
import '../../common/widgets/exchange_offer_card.dart';
import '../../common/widgets/store_product_widgets.dart';
import '../../core/colors/app_colors.dart';
import '../../core/design.dart';
import '../../core/format.dart';
import '../../state/cart_state.dart';
import '../cart/cart_screen.dart';
import 'product_details_view_model.dart';
import 'widgets/product_hero.dart';
import 'widgets/product_included_tiles.dart';
import 'widgets/product_options_card.dart';
import 'widgets/product_specs_card.dart';
import 'widgets/product_summary.dart';

class ProductScreen extends StatelessWidget {
  final int productId;
  final Object? heroTag;

  const ProductScreen({super.key, required this.productId, this.heroTag});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ProductDetailsViewModel(productId: productId)..load(),
      child: _ProductView(heroTag: heroTag),
    );
  }
}

class _ProductView extends StatefulWidget {
  final Object? heroTag;

  const _ProductView({this.heroTag});

  @override
  State<_ProductView> createState() => _ProductViewState();
}

class _ProductViewState extends State<_ProductView> {
  final ScrollController _scroll = ScrollController();

  /// How far the name has faded into the bar, 0 to 1.
  double _titleShown = 0;

  /// Saved for later. Held on the screen rather than in a store: nothing
  /// behind this page persists a shop wishlist yet, so the heart remembers
  /// the tap and nothing more.
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  void _onScroll() {
    // The name appears in the bar only once the hero has scrolled past it,
    // so the top of the page stays as uncluttered as the design asks while
    // a long page never loses track of which phone it is about.
    final next = ((_scroll.offset - 150) / 60).clamp(0.0, 1.0);
    if ((next - _titleShown).abs() > 0.01) {
      setState(() => _titleShown = next);
    }
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _share(Map<String, dynamic> product) async {
    final name = displayName(product['name']);
    await Clipboard.setData(ClipboardData(text: name));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied "$name"')),
    );
  }

  /// Battery health, wherever the backend happened to put it.
  String? _batteryHealth(Map<String, dynamic> p, Map specs) {
    for (final raw in [p['battery_health'], specs['battery_health']]) {
      final s = raw?.toString().trim();
      if (s != null && s.isNotEmpty && s != 'false' && s != 'null') return s;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ProductDetailsViewModel>(
      builder: (context, vm, _) {
        final p = vm.product;
        final variant = vm.selectedVariant;
        final price = vm.price;
        final inStock = vm.inStock;

        final d = IconDesign.of(context);
        final mrp = (p?['new_price'] ?? 0) as num;
        final saving = mrp > price ? mrp - price : 0;

        return Scaffold(
          backgroundColor: d.background,
          body: CustomScrollView(
            controller: _scroll,
            slivers: [
              SliverAppBar(
                pinned: true,
                automaticallyImplyLeading: false,
                titleSpacing: 0,
                backgroundColor: d.background,
                surfaceTintColor: AppColors.transparent,
                shadowColor: d.border,
                elevation: 0,
                scrolledUnderElevation: 0.5,
                systemOverlayStyle: SystemUiOverlayStyle.dark,
                toolbarHeight: 60,
                title: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: IconSpace.screen,
                  ),
                  child: Row(
                    children: [
                      IconActionButton(
                        Icons.arrow_back_rounded,
                        tooltip: 'Back',
                        onTap: () => Navigator.maybePop(context),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: IconSpace.sm,
                          ),
                          child: p == null
                              ? const SizedBox.shrink()
                              : Opacity(
                                  opacity: _titleShown,
                                  child: Text(
                                    displayName(p['name']),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: IconType.product,
                                  ),
                                ),
                        ),
                      ),
                      if (p != null) ...[
                        IconActionButton(
                          Icons.ios_share_rounded,
                          tooltip: 'Share',
                          onTap: () => _share(p),
                        ),
                        AnimatedFavouriteButton(
                          value: _saved,
                          size: IconSize.iconButton,
                          onChanged: (v) => setState(() => _saved = v),
                        ),
                        const SizedBox(width: 2),
                      ],
                      const CartButton(),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: () {
                  if (vm.loading && p == null) {
                    return const IconSkeletonLoader(IconSkeleton.detail);
                  }
                  if (vm.error != null && p == null) {
                    return IconErrorState(error: vm.error, onRetry: vm.load);
                  }
                  if (p == null) return const SizedBox.shrink();

                  final specs = (p['specs'] as Map?) ?? const {};
                  final attributes = (p['attributes'] as List?) ?? const [];
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(
                      IconSpace.screen,
                      IconSpace.sm,
                      IconSpace.screen,
                      IconSpace.xxl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ProductHero(
                          product: p,
                          selectedVariant: variant,
                          savingPct: vm.savingPct,
                          heroTag: widget.heroTag,
                        ),
                        const SizedBox(height: IconSpace.lg + 2),
                        ProductSummary(
                          product: p,
                          price: price,
                          savingPct: vm.savingPct,
                          chosenNames: vm.chosenNames,
                        ),
                        if (attributes.isNotEmpty) ...[
                          const SizedBox(height: IconSpace.lg),
                          ProductOptionsCard(
                            attributes: attributes,
                            chosen: vm.chosen,
                            isAvailable: vm.isAvailable,
                            onSelect: vm.pickOption,
                          ),
                        ],
                        if (variant == null || !inStock) ...[
                          const SizedBox(height: IconSpace.md),
                          IconNotice(
                            variant == null
                                ? 'That combination is not available. Try '
                                      'another storage or colour.'
                                : 'That combination is sold out. Try another '
                                      'storage or colour.',
                            tone: IconNoticeTone.warning,
                          ),
                        ],
                        const SizedBox(height: IconSpace.md),
                        const ExchangeOfferCard(),
                        if (specs.values.any(
                          (v) => v != null && v != false,
                        )) ...[
                          const SizedBox(height: IconSpace.md),
                          ProductSpecsCard(specs: specs),
                        ],
                        const SizedBox(height: IconSpace.md),
                        // The promises close the page. They are reassurance
                        // rather than a thing to decide on, so they sit after
                        // the choices and the specification, where a reader
                        // who has worked their way down finishes on them.
                        ProductIncludedTiles(
                          warrantyMonths: (p['warranty_months'] ?? 0) as int,
                          batteryHealth: _batteryHealth(p, specs),
                        ),
                      ],
                    ),
                  );
                }(),
              ),
            ],
          ),
          bottomNavigationBar: p == null
              ? null
              : Selector<CartState, int>(
                  selector: (_, cart) {
                    final pid = variant?['product_id'];
                    if (pid == null) return 0;
                    for (final item in cart.items) {
                      if (item.productId == pid) return item.qty;
                    }
                    return 0;
                  },
                  builder: (context, qtyInCart, _) {
                    final inBag = inStock && qtyInCart > 0;
                    return TotalBar(
                      label: '',
                      amount: inr(price),
                      note: saving > 0 ? 'You save ${inr(saving)}' : null,
                      actionIcon: !inStock
                          ? null
                          : inBag
                          ? Icons.shopping_bag_outlined
                          : Icons.shopping_cart_outlined,
                      action: !inStock
                          ? 'Sold out'
                          : inBag
                          ? 'Go to bag ($qtyInCart)'
                          : 'Add to cart',
                      onPressed: !inStock
                          ? null
                          : inBag
                          ? () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const CartScreen(),
                              ),
                            )
                          : () {
                              AppHaptics.light();
                              context.read<CartState>().add(
                                CartItem(
                                  productId: variant!['product_id'] as int,
                                  name: vm.variantName,
                                  image: p['image'] as String?,
                                  price: (variant['price'] as num).toDouble(),
                                ),
                              );
                            },
                    );
                  },
                ),
        );
      },
    );
  }
}
