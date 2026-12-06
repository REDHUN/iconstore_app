import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/request_widgets.dart';
import '../../common/widgets/shimmer.dart';
import '../../core/colors/app_colors.dart';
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
    return Scaffold(
      appBar: AppBar(title: const Text('Order')),
      body: Consumer<OrderDetailViewModel>(
        builder: (context, vm, _) {
          if (vm.loading && vm.order == null) {
            return const SingleChildScrollView(
              child: ShimmerDetail(showHero: false),
            );
          }
          if (vm.error != null && vm.order == null) {
            return ErrorView(vm.error!, onRetry: vm.load);
          }
          final o = vm.order!;
          return RefreshIndicator(
            onRefresh: vm.load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (o['awaiting_payment'] == true)
                  RequestBanner.warning(
                    'Payment pending for ${o['name']}. Your order is confirmed and the phone reserved '
                    'only after the payment succeeds.',
                  )
                else if (justPlaced)
                  RequestBanner.success(
                    'Order ${o['name']} confirmed. Thank you for shopping with iCON!',
                  ),
                OrderDetailCard(order: o),
                if (o['pay_url'] != null) ...[
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => launchUrl(
                      Uri.parse('${o['pay_url']}'),
                      mode: LaunchMode.externalApplication,
                    ),
                    child: const Text('Pay now (UPI / card)'),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'After paying, pull down to refresh.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
