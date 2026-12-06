import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/request_widgets.dart';
import '../sell_request_detail/sell_request_detail_screen.dart';
import 'sell_requests_view_model.dart';

class SellRequestsScreen extends StatelessWidget {
  const SellRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SellRequestsViewModel()..load(),
      child: Scaffold(
        appBar: AppBar(title: const Text('My sell requests')),
        body: Consumer<SellRequestsViewModel>(
          builder: (context, vm, _) => RequestRecordListView(
            loading: vm.loading,
            error: vm.error,
            items: vm.items,
            emptyMessage: 'You have not sold a phone yet',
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
    );
  }
}
