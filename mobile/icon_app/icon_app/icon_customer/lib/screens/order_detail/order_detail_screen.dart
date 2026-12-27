import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/design/icon_states.dart';
import '../../common/widgets/request_widgets.dart';
import '../../core/design.dart';
import '../../repositories/payment_repository.dart';
import '../../theme/theme.dart';
import 'order_detail_view_model.dart';
import 'widgets/order_detail_card.dart';

class OrderDetail extends StatelessWidget {
  final int id;
  final bool justPlaced;

  const OrderDetail({super.key, required this.id, this.justPlaced = false});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => OrderDetailViewModel(id: id)..load(),
      child: _OrderDetailView(justPlaced: justPlaced),
    );
  }
}

class _OrderDetailView extends StatelessWidget {
  final bool justPlaced;

  const _OrderDetailView({required this.justPlaced});

  Future<void> _pay(BuildContext context, OrderDetailViewModel vm) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await vm.pay();
    if (!context.mounted) return;
    switch (result) {
      case OrderPaymentPaid():
        showMessage(
          context,
          'Payment received. Your order is confirmed.',
          success: true,
        );
      case OrderPaymentStopped(:final message, :final dismissed):
        // Backing out is a choice, not a failure: it is stated once, quietly.
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
        if (!dismissed) await vm.load();
      case OrderPaymentFailed(:final error):
        showMessage(context, error);
        await vm.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    return Scaffold(
      backgroundColor: d.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The large title the orders list it came from uses, rather than the
          // Material AppBar that made this screen look like another app.
          Consumer<OrderDetailViewModel>(
            builder: (context, vm, _) => PageHeader(
              'Order',
              back: true,
              subtitle: vm.order == null ? null : '${vm.order!['name'] ?? ''}',
            ),
          ),
          Expanded(
            child: Consumer<OrderDetailViewModel>(
              builder: (context, vm, _) {
                if (vm.loading && vm.order == null) {
                  return const IconSkeletonLoader(IconSkeleton.list);
                }
                if (vm.error != null && vm.order == null) {
                  return IconErrorState(error: vm.error, onRetry: vm.load);
                }
                final o = vm.order!;
                return RefreshIndicator(
                  onRefresh: vm.load,
                  color: context.colors.mainInk,
                  backgroundColor: d.card,
                  child: ListView(
                    padding: IconSpace.listPad,
                    children: [
                      if (o['awaiting_payment'] == true)
                        RequestBanner.warning(
                          'Payment pending for ${o['name']}. Your order is '
                          'confirmed and the phone reserved only after the '
                          'payment succeeds.',
                        )
                      else if (justPlaced)
                        RequestBanner.success(
                          'Order ${o['name']} confirmed. Thank you for '
                          'shopping with iCON!',
                        ),
                      OrderDetailCard(order: o),
                      // Payment happens in Razorpay's own sheet, over this
                      // screen. The buyer stays in the app, and the order
                      // updates itself the moment the server verifies it.
                      if (o['awaiting_payment'] == true) ...[
                        const SizedBox(height: IconSpace.lg),
                        FilledButton(
                          onPressed: vm.paying ? null : () => _pay(context, vm),
                          child: Text(
                            vm.paying
                                ? 'Opening payment…'
                                : 'Pay now (UPI / card)',
                          ),
                        ),
                        const SizedBox(height: IconSpace.sm),
                        Text(
                          'UPI, cards, net banking and EMI, through Razorpay.',
                          textAlign: TextAlign.center,
                          style: context.iconType.caption.copyWith(
                            fontSize: 12,
                            color: d.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
