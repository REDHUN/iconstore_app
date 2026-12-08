import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_empty_state.dart';
import '../../common/widgets/common.dart';
import '../../common/widgets/design/icon_primitives.dart';
import '../../common/widgets/exchange_offer_card.dart';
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
    final d = IconDesign.of(context);

    // The three parts of this screen listen to the cart separately. It used to
    // be one `Consumer` around the whole `Scaffold`, so changing a quantity
    // rebuilt the header, every other row and the total bar as well.
    return Scaffold(
      backgroundColor: d.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Selector<CartState, (int, bool)>(
            selector: (_, c) => (c.count, c.items.isEmpty),
            builder: (context, s, _) => PageHeader(
              'Your cart',
              back: true,
              subtitle: s.$2 ? null : '${s.$1} ${s.$1 == 1 ? 'item' : 'items'}',
            ),
          ),
          Expanded(
            child: Consumer<CartState>(
              builder: (context, cart, _) => cart.items.isEmpty
                  ? AnimatedEmptyState(
                      kind: EmptyStateKind.cart,
                      actionLabel: 'Browse phones',
                      onAction: () => Navigator.pop(context),
                    )
                  : ListView(
                      padding: IconSpace.listPad,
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
                                    width: 58,
                                    child: IconImagePanel(
                                      height: 62,
                                      padding: const EdgeInsets.all(
                                        IconSpace.xs + 1,
                                      ),
                                      child: NetImage(item.image, height: 52),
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
                        const SizedBox(height: IconSpace.xs),
                        const ExchangeOfferCard(),
                      ],
                    ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Selector<CartState, (double, double, bool)>(
        selector: (_, c) => (c.netTotal, c.exchangeCredit, c.items.isEmpty),
        builder: (context, s, _) => s.$3
            ? const SizedBox.shrink()
            : TotalBar(
                label: s.$2 > 0 ? 'Net total' : 'Total',
                amount: inr(s.$1),
                action: 'Checkout',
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
