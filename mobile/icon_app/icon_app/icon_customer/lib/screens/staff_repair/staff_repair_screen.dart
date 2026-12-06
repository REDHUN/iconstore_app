import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/customer_card.dart';
import '../../common/widgets/shimmer.dart';
import 'staff_repair_view_model.dart';
import 'widgets/staff_repair_card.dart';

class RepairJobScreen extends StatelessWidget {
  final int id;

  const RepairJobScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => StaffRepairViewModel(id: id)..load(),
      child: const _StaffRepairView(),
    );
  }
}

class _StaffRepairView extends StatelessWidget {
  const _StaffRepairView();

  Future<void> _post(
    BuildContext context,
    StaffRepairViewModel vm,
    String action,
    Map<String, dynamic> body,
    String doneMessage,
  ) async {
    final err = await vm.runAction(action, body);
    if (!context.mounted) return;
    if (err != null) {
      showMessage(context, err);
    } else {
      showMessage(context, doneMessage, success: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<StaffRepairViewModel>(
      builder: (context, vm, _) {
        final r = vm.booking;
        if (vm.loading && r == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Repair')),
            body: const SingleChildScrollView(
              child: ShimmerDetail(showHero: false),
            ),
          );
        }
        if (vm.error != null && r == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Repair')),
            body: ErrorView(vm.error!, onRetry: vm.load),
          );
        }
        final booking = r!;
        final next = vm.nextStep;
        return Scaffold(
          appBar: AppBar(title: Text('${booking['name']}')),
          body: RefreshIndicator(
            onRefresh: vm.load,
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                StaffRepairDetailCard(booking: booking),
                const SizedBox(height: 10),
                CustomerCard(
                  name: booking['customer']?.toString(),
                  phone: booking['phone']?.toString(),
                  address: booking['address'] as Map?,
                  store: booking['store'] as Map?,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: vm.busy
                            ? null
                            : () async {
                                final imei = await askText(
                                  context,
                                  'Device IMEI',
                                  hint: '15 digits',
                                  type: TextInputType.number,
                                );
                                if (imei != null &&
                                    imei.isNotEmpty &&
                                    context.mounted) {
                                  await _post(context, vm, 'status', {
                                    'imei': imei,
                                  }, 'IMEI saved');
                                }
                              },
                        icon: const Icon(Icons.qr_code_2),
                        label: const Text('IMEI'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: vm.busy
                            ? null
                            : () async {
                                final note = await askText(
                                  context,
                                  'Add a note',
                                );
                                if (note != null &&
                                    note.isNotEmpty &&
                                    context.mounted) {
                                  await _post(context, vm, 'status', {
                                    'note': note,
                                  }, 'Note added');
                                }
                              },
                        icon: const Icon(Icons.note_add_outlined),
                        label: const Text('Note'),
                      ),
                    ),
                  ],
                ),
                if (booking['technician'] == null) ...[
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: vm.busy
                        ? null
                        : () => _post(
                            context,
                            vm,
                            'assign',
                            {},
                            'Assigned to you',
                          ),
                    child: const Text('Assign to me'),
                  ),
                ],
              ],
            ),
          ),
          bottomNavigationBar: next == null
              ? null
              : BottomAction(
                  child: FilledButton(
                    onPressed: vm.busy
                        ? null
                        : () => _post(context, vm, 'status', {
                            'action': next.$1,
                          }, '${next.$2} - done'),
                    child: Text(vm.busy ? 'Please wait...' : next.$2),
                  ),
                ),
        );
      },
    );
  }
}
