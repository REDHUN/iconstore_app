import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/design/icon_primitives.dart';
import '../../common/widgets/shimmer.dart';
import '../../common/widgets/store_product_widgets.dart';
import '../../core/colors/app_colors.dart';
import '../../core/design.dart';
import '../../core/format.dart';
import '../../state/cart_state.dart';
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

        return Scaffold(
          backgroundColor: AppColors.background,
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                automaticallyImplyLeading: false,
                titleSpacing: 0,
                backgroundColor: AppColors.background,
                surfaceTintColor: AppColors.transparent,
                shadowColor: AppColors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                systemOverlayStyle: SystemUiOverlayStyle.dark,
                shape: const Border(
                  bottom: BorderSide(color: AppColors.border),
                ),
                toolbarHeight: 56,
                title: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: IconSpace.sm),
                  child: Row(
                    children: [
                      IconActionButton(
                        Icons.arrow_back_rounded,
                        tooltip: 'Back',
                        onTap: () => Navigator.maybePop(context),
                      ),
                      const Spacer(),
                      const CartButton(),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: () {
                  if (vm.loading && p == null) {
                    return const ShimmerDetail();
                  }
                  if (vm.error != null && p == null) {
                    return ErrorView(vm.error!, onRetry: vm.load);
                  }
                  if (p == null) return const SizedBox.shrink();

                  final specs = (p['specs'] as Map?) ?? const {};
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ProductHero(
                          product: p,
                          savingPct: vm.savingPct,
                          heroTag: heroTag,
                        ),
                        const SizedBox(height: 20),
                        ProductSummary(
                          product: p,
                          price: price,
                          savingPct: vm.savingPct,
                          chosenNames: vm.chosenNames,
                        ),
                        const SizedBox(height: 20),
                        ProductIncludedTiles(
                          warrantyMonths: (p['warranty_months'] ?? 0) as int,
                        ),
                        for (final a
                            in (p['attributes'] as List?) ?? const []) ...[
                          const SizedBox(height: 20),
                          ProductAttributeSelector(
                            attribute: Map<String, dynamic>.from(a as Map),
                            chosenValueId: vm.chosen[a['id']],
                            isAvailable: vm.isAvailable,
                            onSelect: vm.pickOption,
                          ),
                        ],
                        if (variant == null || !inStock) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.headerSurface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.headerBorder),
                            ),
                            child: Text(
                              variant == null
                                  ? 'This combination is not available.'
                                  : 'This combination is sold out.',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.headerMuted,
                              ),
                            ),
                          ),
                        ],
                        if (specs.values.any(
                          (v) => v != null && v != false,
                        )) ...[
                          const SizedBox(height: 20),
                          const Text(
                            'Key specifications',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              color: AppColors.headerInk,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ProductSpecsCard(specs: specs),
                        ],
                      ],
                    ),
                  );
                }(),
              ),
            ],
          ),
          bottomNavigationBar: p == null
              ? null
              : TotalBar(
                  label: 'Total',
                  amount: inr(price),
                  action: inStock ? 'Add to bag' : 'Sold out',
                  background: AppColors.background,
                  accent: AppColors.primary,
                  onAccent: AppColors.onPrimary,
                  labelColor: AppColors.textSecondary,
                  amountColor: AppColors.textPrimary,
                  borderColor: AppColors.border,
                  onPressed: inStock
                      ? () {
                          context.read<CartState>().add(
                            CartItem(
                              productId: variant!['product_id'] as int,
                              name: vm.variantName,
                              image: p['image'] as String?,
                              price: (variant['price'] as num).toDouble(),
                            ),
                          );
                          showMessage(context, 'Added to bag', success: true);
                        }
                      : null,
                ),
        );
      },
    );
  }
}
