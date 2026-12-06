import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_empty_state.dart';
import '../../common/widgets/common.dart';
import '../../common/widgets/request_widgets.dart';
import '../../core/design.dart';
import '../repair_detail/repair_detail_screen.dart';
import 'repairs_view_model.dart';

class RepairsScreen extends StatelessWidget {
  const RepairsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => RepairsViewModel()..load(),
      child: const _RepairsView(),
    );
  }
}

class _RepairsView extends StatelessWidget {
  const _RepairsView();

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    return Scaffold(
      backgroundColor: d.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Consumer<RepairsViewModel>(
            builder: (context, vm, _) => PageHeader(
              'My repairs',
              back: true,
              subtitle: vm.items.isEmpty
                  ? null
                  : '${vm.items.length} ${vm.items.length == 1 ? 'booking' : 'bookings'}',
            ),
          ),
          Expanded(
            child: Consumer<RepairsViewModel>(
              builder: (context, vm, _) => RequestRecordListView(
                loading: vm.loading,
                error: vm.error,
                items: vm.items,
                emptyKind: EmptyStateKind.orders,
                emptyTitle: 'No repairs yet',
                emptyMessage:
                    'Book a screen, battery or camera repair and track its '
                    'progress here.',
                emptyActionLabel: 'Book a repair',
                onEmptyAction: () => Navigator.maybePop(context),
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
        ],
      ),
    );
  }
}
