import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_empty_state.dart';
import '../../common/widgets/common.dart';
import '../../common/widgets/request_widgets.dart';
import '../../core/design.dart';
import '../order_detail/order_detail_screen.dart';
import 'orders_view_model.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => OrdersViewModel()..load(),
      child: const _OrdersView(),
    );
  }
}

class _OrdersView extends StatelessWidget {
  const _OrdersView();

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    return Scaffold(
      backgroundColor: d.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The same large title the cart, account and profile screens use,
          // rather than a Material AppBar — the record screens were the only
          // place in the app that still showed one.
          Consumer<OrdersViewModel>(
            builder: (context, vm, _) => PageHeader(
              'My orders',
              back: true,
              subtitle: vm.items.isEmpty
                  ? null
                  : '${vm.items.length} ${vm.items.length == 1 ? 'order' : 'orders'}',
            ),
          ),
          Expanded(
            child: Consumer<OrdersViewModel>(
              builder: (context, vm, _) => RequestRecordListView(
                loading: vm.loading,
                error: vm.error,
                items: vm.items,
                emptyKind: EmptyStateKind.orders,
                emptyActionLabel: 'Start shopping',
                onEmptyAction: () => Navigator.maybePop(context),
                onRefresh: vm.load,
                subtitleBuilder: (r) =>
                    '${r['name'] ?? ''} · ${r['item_count']} item(s)',
                amountBuilder: (r) => (r['amount_total'] as num?) ?? 0,
                onTapItem: (r) async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OrderDetail(id: r['id'] as int),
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
