import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../core/format.dart';
import '../../state/cart_state.dart';
import '../../theme/theme.dart';
import '../../ui/components/amount_bar.dart';
import '../checkout/checkout_screen.dart';
import '../login/login_screen.dart';
import '../shell/widgets/sky_sheet_page.dart';
import 'cart_view_model.dart';
import 'widgets/cart_empty.dart';
import 'widgets/cart_exchange.dart';
import 'widgets/cart_line.dart';
import 'widgets/cart_totals.dart';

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

  Future<void> _checkout(BuildContext context) async {
    if (!await ensureLoggedIn(context) || !context.mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CheckoutScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The parts of this screen listen to the cart separately: the number of
    // items, which phones there are, each phone to its own quantity, the
    // exchange, the price list and the bar. A new quantity does not draw the
    // sky, the other phones or the exchange again.
    return SkySheetPage(
      title: (_, ink) => Selector<CartState, int>(
        selector: (_, cart) => cart.count,
        builder: (_, count, _) => SkyTitle(
          'Your cart',
          under: count == 0 ? null : '$count ${count == 1 ? 'item' : 'items'}',
          ink: ink,
        ),
      ),
      bar: Selector<CartState, (double, double, bool)>(
        selector: (_, c) => (c.netTotal, c.exchangeCredit, c.items.isEmpty),
        builder: (context, s, _) => s.$3
            ? const SizedBox.shrink()
            : AmountBar(
                label: s.$2 > 0 ? 'Net total' : 'Total',
                amount: inr(s.$1),
                amountStyle: AppCart.barTotal(context.text),
                action: 'Checkout',
                actionWidth: AppCart.barButton,
                onPressed: () => _checkout(context),
              ),
      ),
      child: Selector<CartState, List<CartItem>>(
        selector: (_, cart) => [...cart.items],
        builder: (context, items, _) => items.isEmpty
            ? CartEmpty(onBrowse: () => Navigator.pop(context))
            : _filled(context, items),
      ),
    );
  }

  Widget _filled(BuildContext context, List<CartItem> items) => ListView(
    padding: SkySheetPage.sides(
      context,
    ).copyWith(top: AppCart.pageTop, bottom: AppCart.pageFoot),
    children: [
      for (final item in items)
        Padding(
          key: ObjectKey(item),
          padding: const EdgeInsets.only(bottom: AppCart.gap),
          child: CartLine(
            item: item,
            onQuantity: (qty) =>
                context.read<CartViewModel>().setQuantity(item.productId, qty),
            onRemove: () => _removeWithUndo(context, item),
          ),
        ),
      const CartExchange(),
      const CartTotals(),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppCart.taxesSide,
          AppCart.gap,
          AppCart.taxesSide,
          0,
        ),
        child: Text(
          'Taxes and delivery are calculated on the order.',
          style: AppCart.small(context.text),
        ),
      ),
    ],
  );
}
