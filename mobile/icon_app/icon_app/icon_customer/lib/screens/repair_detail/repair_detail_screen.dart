import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/open_pages.dart';
import '../../common/widgets/common.dart';
import '../../common/widgets/design/icon_states.dart';
import '../../common/widgets/request_widgets.dart';
import '../../core/design.dart';
import 'repair_detail_view_model.dart';
import 'widgets/repair_detail_card.dart';

class RepairDetail extends StatelessWidget {
  final int id;
  final bool justBooked;

  const RepairDetail({super.key, required this.id, this.justBooked = false});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => RepairDetailViewModel(id: id)..load(),
      child: LivePage(
        model: NewsModel.repair,
        id: (_) => id,
        refresh: (context) => context.read<RepairDetailViewModel>().refresh(),
        child: _RepairDetailView(justBooked: justBooked),
      ),
    );
  }
}

class _RepairDetailView extends StatelessWidget {
  final bool justBooked;

  const _RepairDetailView({required this.justBooked});

  Future<void> _handleCancel(
    BuildContext context,
    RepairDetailViewModel vm,
  ) async {
    if (!await confirmCancelRequest(context, 'Cancel this repair?')) return;
    final res = await vm.cancel();
    if (!res.success && context.mounted && res.error != null) {
      showMessage(context, res.error!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    return Scaffold(
      backgroundColor: d.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The large title, matching the list this screen was opened from.
          Consumer<RepairDetailViewModel>(
            builder: (context, vm, _) => PageHeader(
              'Repair',
              back: true,
              subtitle: vm.booking == null
                  ? null
                  : '${vm.booking!['name'] ?? ''}',
            ),
          ),
          Expanded(
            child: Consumer<RepairDetailViewModel>(
              builder: (context, vm, _) {
                if (vm.loading && vm.booking == null) {
                  return const IconSkeletonLoader(IconSkeleton.list);
                }
                if (vm.error != null && vm.booking == null) {
                  return IconErrorState(error: vm.error, onRetry: vm.load);
                }
                final r = vm.booking!;
                return ListView(
                  padding: IconSpace.listPad,
                  children: [
                    if (justBooked)
                      RequestBanner.success(
                        'Repair booked! Reference ${r['name']}. We will call '
                        'you to confirm.',
                      ),
                    RepairDetailCard(booking: r),
                    const SizedBox(height: IconSpace.md),
                    StatusTimeline(
                      steps: const [
                        ('booked', 'Booked'),
                        ('confirmed', 'Confirmed'),
                        ('in_progress', 'Repairing'),
                        ('ready', 'Ready'),
                        ('done', 'Delivered'),
                      ],
                      state: '${r['state'] ?? ''}',
                    ),
                    if (r['can_cancel'] == true) ...[
                      const SizedBox(height: IconSpace.lg),
                      OutlinedButton(
                        onPressed: vm.cancelling
                            ? null
                            : () => _handleCancel(context, vm),
                        child: const Text('Cancel repair'),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
