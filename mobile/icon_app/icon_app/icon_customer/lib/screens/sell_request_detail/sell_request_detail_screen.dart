import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/request_widgets.dart';
import '../../common/widgets/shimmer.dart';
import 'sell_request_detail_view_model.dart';
import 'widgets/sell_request_detail_card.dart';

class SellRequestDetail extends StatelessWidget {
  final int id;
  final bool justBooked;

  const SellRequestDetail({
    super.key,
    required this.id,
    this.justBooked = false,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SellRequestDetailViewModel(id: id)..load(),
      child: _SellRequestDetailView(justBooked: justBooked),
    );
  }
}

class _SellRequestDetailView extends StatelessWidget {
  final bool justBooked;

  const _SellRequestDetailView({required this.justBooked});

  Future<void> _handleCancel(
    BuildContext context,
    SellRequestDetailViewModel vm,
  ) async {
    if (!await confirmCancelRequest(context, 'Cancel this sell request?')) {
      return;
    }
    final res = await vm.cancel();
    if (!res.success && context.mounted && res.error != null) {
      showMessage(context, res.error!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sell request')),
      body: Consumer<SellRequestDetailViewModel>(
        builder: (context, vm, _) {
          if (vm.loading && vm.request == null) {
            return const SingleChildScrollView(
              child: ShimmerDetail(showHero: false),
            );
          }
          if (vm.error != null && vm.request == null) {
            return ErrorView(vm.error!, onRetry: vm.load);
          }
          final r = vm.request!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (justBooked)
                RequestBanner.success(
                  'Pickup booked! Reference ${r['name']}. Our agent will call before arriving.',
                ),
              SellRequestDetailCard(request: r),
              const SizedBox(height: 12),
              StatusTimeline(
                steps: const [
                  ('new', 'Pickup requested'),
                  ('scheduled', 'Pickup scheduled'),
                  ('inspected', 'Device inspected'),
                  ('purchased', 'Device collected'),
                  ('paid', 'Payment sent'),
                ],
                state: '${r['state'] ?? ''}',
              ),
              if (r['can_cancel'] == true) ...[
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: vm.cancelling
                      ? null
                      : () => _handleCancel(context, vm),
                  child: const Text('Cancel request'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
