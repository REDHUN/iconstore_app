import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/request_widgets.dart';
import '../repair_detail/repair_detail_screen.dart';
import 'repairs_view_model.dart';

class RepairsScreen extends StatelessWidget {
  const RepairsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => RepairsViewModel()..load(),
      child: Scaffold(
        appBar: AppBar(title: const Text('My repairs')),
        body: Consumer<RepairsViewModel>(
          builder: (context, vm, _) => RequestRecordListView(
            loading: vm.loading,
            error: vm.error,
            items: vm.items,
            emptyMessage: 'No repairs yet',
            onRefresh: vm.load,
            subtitleBuilder: (r) => '${r['name'] ?? ''}',
            amountBuilder: (r) => (r['amount_total'] as num?) ?? 0,
            onTapItem: (r) async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RepairDetail(id: r['id'] as int),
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
