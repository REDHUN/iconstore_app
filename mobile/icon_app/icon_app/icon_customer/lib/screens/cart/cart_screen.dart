import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_empty_state.dart';
import '../../common/widgets/common.dart';
import '../../common/widgets/design/icon_primitives.dart';
import '../../core/colors/app_colors.dart';
import '../../core/design.dart';
import '../../core/format.dart';
import '../../state/cart_state.dart';
import '../checkout/checkout_screen.dart';
import '../login/login_screen.dart';
import 'cart_view_model.dart';
import 'widgets/qty_stepper.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => CartViewModel(c.read<CartState>()),
      child: const _CartView(),
    );
  }
}

class _CartView extends StatelessWidget {
  const _CartView();

  void _removeWithUndo(BuildContext context, CartItem item) {
    final vm = context.read<CartViewModel>();
    final index = vm.removeItem(item);
    if (index < 0) return;
    AppHaptics.light();
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${item.name} removed'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => vm.restoreItem(index, item),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.read<CartViewModel>();
    return Consumer<CartState>(
      builder: (context, cart, _) => Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              'Your cart',
              back: true,
              subtitle: cart.items.isEmpty
                  ? null
                  : '${cart.count} ${cart.count == 1 ? 'item' : 'items'}',
            ),
            Expanded(
              child: cart.items.isEmpty
                  ? AnimatedEmptyState(
                      kind: EmptyStateKind.cart,
                      actionLabel: 'Browse phones',
                      onAction: () => Navigator.pop(context),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(
                        IconSpace.screen,
                        IconSpace.md,
                        IconSpace.screen,
                        IconSpace.xxl,
                      ),
                      children: [
                        for (final item in cart.items)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: IconSpace.md,
                            ),
                            child: IconCard(
                              padding: const EdgeInsets.all(IconSpace.md),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 66,
                                    child: IconImagePanel(
                                      height: 70,
                                      padding: const EdgeInsets.all(6),
                                      child: NetImage(item.image, height: 58),
                                    ),
                                  ),
                                  const SizedBox(width: IconSpace.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: IconType.product,
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          inr(item.price),
                                          style: IconType.caption,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          inr(item.price * item.qty),
                                          style: IconType.price.copyWith(
                                            fontSize: 16,
                                          ),
                                        ),
                                        const SizedBox(height: IconSpace.sm),
                                        QtyStepper(
                                          qty: item.qty,
                                          onChanged: (v) =>
                                              vm.setQuantity(item.productId, v),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconActionButton(
                                    Icons.delete_outline_rounded,
                                    tooltip: 'Remove',
                                    onTap: () => _removeWithUndo(context, item),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
        bottomNavigationBar: cart.items.isEmpty
            ? null
            : TotalBar(
                label: 'Total',
                amount: inr(cart.total),
                action: 'Checkout',
                background: AppColors.background,
                accent: AppColors.primary,
                onAccent: AppColors.onPrimary,
                labelColor: AppColors.textSecondary,
                amountColor: AppColors.textPrimary,
                borderColor: AppColors.border,
                onPressed: () async {
                  if (!await ensureLoggedIn(context) || !context.mounted) {
                    return;
                  }
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CheckoutScreen()),
                  );
                },
              ),
      ),
    );
  }
}
