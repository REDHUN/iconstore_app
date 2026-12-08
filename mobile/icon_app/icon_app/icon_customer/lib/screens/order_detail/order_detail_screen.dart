import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/design/icon_states.dart';
import '../../common/widgets/request_widgets.dart';
import '../../core/design.dart';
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
                  color: d.primary,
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
                      if (o['pay_url'] != null) ...[
                        const SizedBox(height: IconSpace.lg),
                        FilledButton(
                          onPressed: () => launchUrl(
                            Uri.parse('${o['pay_url']}'),
                            mode: LaunchMode.externalApplication,
                          ),
                          child: const Text('Pay now (UPI / card)'),
                        ),
                        const SizedBox(height: IconSpace.sm),
                        Text(
                          'After paying, pull down to refresh.',
                          textAlign: TextAlign.center,
                          style: IconType.caption.copyWith(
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
