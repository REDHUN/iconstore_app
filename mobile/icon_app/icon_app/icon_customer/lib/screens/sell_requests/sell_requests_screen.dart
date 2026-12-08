import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_empty_state.dart';
import '../../common/widgets/common.dart';
import '../../common/widgets/request_widgets.dart';
import '../../core/design.dart';
import '../sell_request_detail/sell_request_detail_screen.dart';
import '../sell_start/sell_start_screen.dart';
import 'sell_requests_view_model.dart';

class SellRequestsScreen extends StatelessWidget {
  const SellRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SellRequestsViewModel()..load(),
      child: const _SellRequestsView(),
    );
  }
}

class _SellRequestsView extends StatelessWidget {
  const _SellRequestsView();

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    return Scaffold(
      backgroundColor: d.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Consumer<SellRequestsViewModel>(
            builder: (context, vm, _) => PageHeader(
              'My sell requests',
              back: true,
              subtitle: vm.items.isEmpty
                  ? null
                  : '${vm.items.length} ${vm.items.length == 1 ? 'request' : 'requests'}',
            ),
          ),
          Expanded(
            child: Consumer<SellRequestsViewModel>(
              builder: (context, vm, _) => RequestRecordListView(
                loading: vm.loading,
                error: vm.error,
                items: vm.items,
                emptyKind: EmptyStateKind.listings,
                emptyTitle: 'No sell requests yet',
                emptyMessage:
                    'Get a price for the phone you are not using. The quote '
                    'and its pickup show up here.',
                emptyActionLabel: 'Sell a phone',
                // Popping would land them back on Account, not on the thing
                // the button names.
                onEmptyAction: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SellStartScreen()),
                  );
                  await vm.load();
                },
                onRefresh: vm.load,
                subtitleBuilder: (r) => '${r['name'] ?? ''}',
                amountBuilder: (r) =>
                    ((r['final_price'] ?? 0) > 0
                            ? r['final_price']
                            : r['quoted_price'])
                        as num? ??
                    0,
                onTapItem: (r) async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SellRequestDetail(id: r['id'] as int),
                    ),
                  );
                  await vm.load();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
