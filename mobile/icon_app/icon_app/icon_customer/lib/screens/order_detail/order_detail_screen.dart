import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/open_pages.dart';
import '../../common/widgets/common.dart';
import '../../common/widgets/design/icon_states.dart';
import '../../common/widgets/request_widgets.dart';
import '../../core/design.dart';
import '../../core/format.dart';
import '../../repositories/payment_repository.dart';
import '../../theme/theme.dart';
import '../../ui/components/app_feedback.dart';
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
      child: LivePage(
        model: NewsModel.order,
        id: (_) => id,
        refresh: (context) => context.read<OrderDetailViewModel>().refresh(),
        child: _OrderDetailView(justPlaced: justPlaced),
      ),
    );
  }
}

class _OrderDetailView extends StatelessWidget {
  final bool justPlaced;

  const _OrderDetailView({required this.justPlaced});

  /// The way of this order. The shop says which steps it has: a phone that our
  /// own staff bring is never with a courier. One that does not say so yet has
  /// these four.
  static List<(String, String)> _steps(Map<String, dynamic> o) => [
    if (o['steps'] case final List steps)
      for (final step in steps) ('${(step as Map)['key']}', '${step['label']}')
    else ...const [
      ('confirmed', 'Order confirmed'),
      ('packed', 'Packed'),
      ('out_for_delivery', 'Out for delivery'),
      ('delivered', 'Delivered'),
    ],
  ];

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
        showAppMessage(messenger, kind: MessageKind.note, text: message);
        if (!dismissed) await vm.load();
      case OrderPaymentFailed(:final error):
        showMessage(context, error);
        await vm.load();
    }
  }

  /// What the customer has to know before anything else, or null.
  Widget? _banner(Map<String, dynamic> o) {
    if (o['awaiting_payment'] == true) {
      return RequestBanner.warning(
        'Payment pending for ${o['name']}. Your order is '
        'confirmed and the phone reserved only after the '
        'payment succeeds.',
      );
    }
    if (o['can_pay'] == true) {
      return RequestBanner.warning(
        'Payment pending for ${o['name']}. Your phone is kept for you, and '
        'leaves the shop after the payment.',
      );
    }
    final refund = (o['refund_due'] as num?) ?? 0;
    if (refund > 0) {
      return RequestBanner.warning(
        '${o['name']} was cancelled. Your payment of ${inr(refund)} will be '
        'refunded.',
      );
    }
    if (justPlaced) {
      return RequestBanner.success(
        'Order ${o['name']} confirmed. Thank you for '
        'shopping with iCON!',
      );
    }
    return null;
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
                      ?_banner(o),
                      OrderDetailCard(order: o),
                      // Payment happens in Razorpay's own sheet, over this
                      // screen. The buyer stays in the app, and the order
                      // updates itself the moment the server verifies it.
                      if (o['awaiting_payment'] == true ||
                          o['can_pay'] == true) ...[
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
                      // A shop that does not send the steps yet shows none.
                      if (_steps(o).any((s) => s.$1 == o['stage'])) ...[
                        const SizedBox(height: IconSpace.md),
                        StatusTimeline(
                          steps: _steps(o),
                          state: '${o['stage']}',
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
