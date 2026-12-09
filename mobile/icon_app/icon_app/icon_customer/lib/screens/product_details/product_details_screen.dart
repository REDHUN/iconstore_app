import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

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
import 'widgets/product_attribute_selector.dart';
import 'widgets/product_hero.dart';
import 'widgets/product_included_tiles.dart';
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

class _ProductView extends StatelessWidget {
  final Object? heroTag;

  const _ProductView({this.heroTag});

  @override
  Widget build(BuildContext context) {
    return Consumer<ProductDetailsViewModel>(
      builder: (context, vm, _) {
        final p = vm.product;
        final variant = vm.selectedVariant;
        final price = vm.price;
        final inStock = vm.inStock;

        final d = IconDesign.of(context);

        return Scaffold(
          backgroundColor: d.background,
          body: CustomScrollView(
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
                            horizontal: IconSpace.md,
                          ),
                          child: p == null
                              ? const SizedBox.shrink()
                              : Text(
                                  '${p['name'] ?? ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: IconType.product,
                                ),
                        ),
                      ),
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
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(
                      IconSpace.screen,
                      IconSpace.xl,
                      IconSpace.screen,
                      IconSpace.xxl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ProductHero(
                          product: p,
                          savingPct: vm.savingPct,
                          heroTag: heroTag,
                        ),
                        const SizedBox(height: IconSpace.xl),
                        ProductSummary(
                          product: p,
                          price: price,
                          savingPct: vm.savingPct,
                          chosenNames: vm.chosenNames,
                        ),
                        for (final a
                            in (p['attributes'] as List?) ?? const []) ...[
                          const SizedBox(height: IconSpace.md),
                          ProductAttributeSelector(
                            attribute: Map<String, dynamic>.from(a as Map),
                            chosenValueId: vm.chosen[a['id']],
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
                        const SizedBox(height: IconSpace.lg),
                        const ExchangeOfferCard(),
                        if (specs.values.any(
                          (v) => v != null && v != false,
                        )) ...[
                          const SizedBox(height: IconSpace.xl),
                          Text('Key specifications', style: IconType.section),
                          const SizedBox(height: IconSpace.md),
                          ProductSpecsCard(specs: specs),
                        ],
                        const SizedBox(height: IconSpace.xl),
                        ProductIncludedTiles(
                          warrantyMonths: (p['warranty_months'] ?? 0) as int,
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
                      label: 'Total',
                      amount: inr(price),
                      action: !inStock
                          ? 'Sold out'
                          : inBag
                          ? 'Go to bag ($qtyInCart)'
                          : 'Add to bag',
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
