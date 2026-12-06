import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/request_widgets.dart';
import '../order_detail/order_detail_screen.dart';
import 'orders_view_model.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => OrdersViewModel()..load(),
      child: Scaffold(
        appBar: AppBar(title: const Text('My orders')),
        body: Consumer<OrdersViewModel>(
          builder: (context, vm, _) => RequestRecordListView(
            loading: vm.loading,
            error: vm.error,
            items: vm.items,
            emptyMessage: 'No orders yet',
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
    );
  }
}
