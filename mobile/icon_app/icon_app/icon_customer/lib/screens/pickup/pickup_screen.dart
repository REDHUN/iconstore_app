import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/customer_card.dart';
import '../../common/widgets/shimmer.dart';
import '../../core/format.dart';
import 'pickup_view_model.dart';
import 'widgets/pickup_summary_cards.dart';

class PickupScreen extends StatelessWidget {
  final int id;

  const PickupScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PickupViewModel(id: id)..load(),
      child: const _PickupView(),
    );
  }
}

class _PickupView extends StatelessWidget {
  const _PickupView();

  Future<void> _run(
    BuildContext context,
    Future<Object?> Function() task,
    String? doneMessage,
  ) async {
    final err = await task();
    if (!context.mounted) return;
    if (err != null) {
      showMessage(context, err);
    } else if (doneMessage != null) {
      showMessage(context, doneMessage, success: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PickupViewModel>(
      builder: (context, vm, _) {
        final o = vm.order;
        return Scaffold(
          appBar: AppBar(title: Text('${o?['name'] ?? 'Pickup'}')),
          body: vm.loading && o == null
              ? const SingleChildScrollView(
                  child: ShimmerDetail(showHero: false),
                )
              : vm.error != null && o == null
              ? Center(child: Text('${vm.error}'))
              : RefreshIndicator(
                  onRefresh: vm.load,
                  child: ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      PickupDeviceCard(order: o!),
                      const SizedBox(height: 10),
                      CustomerCard(
                        name: o['customer']?.toString(),
                        phone: o['phone']?.toString(),
                        address: o['address'] as Map?,
                        store: o['store'] as Map?,
                      ),
                      const SizedBox(height: 10),
                      PickupPriceCard(order: o, editable: vm.editable),
                      const SizedBox(height: 14),
                      const Text(
                        'Device inspection',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: vm.imeiController,
                        enabled: vm.editable,
                        keyboardType: TextInputType.number,
                        maxLength: 15,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'IMEI (dial *#06#)',
                          counterText: '',
                          prefixIcon: Icon(Icons.qr_code_2),
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final raw in (o['questions'] as List?) ?? const [])
                        PickupInspectionQuestionCard(
                          question: Map<String, dynamic>.from(raw as Map),
                          editable: vm.editable,
                          selectedSingleId: vm.singleAnswers[raw['id']],
                          selectedMultiIds: vm.multiAnswers,
                          onSelect: (single, qId, optId) => vm.toggleOption(
                            isSingle: single,
                            questionId: qId,
                            optionId: optId,
                          ),
                        ),
                      if (vm.editable)
                        OutlinedButton.icon(
                          onPressed: vm.busy
                              ? null
                              : () => _run(
                                  context,
                                  vm.saveInspection,
                                  'Inspection saved - price updated',
                                ),
                          icon: const Icon(Icons.calculate_outlined),
                          label: const Text('Save inspection & recalculate'),
                        ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
          bottomNavigationBar: o == null
              ? null
              : BottomAction(child: _action(context, vm, o)),
        );
      },
    );
  }

  Widget _action(
    BuildContext context,
    PickupViewModel vm,
    Map<String, dynamic> o,
  ) {
    final state = o['state'];
    if (vm.busy) {
      return const FilledButton(onPressed: null, child: Text('Please wait...'));
    }
    switch (state) {
      case 'new':
      case 'scheduled':
        return Row(
          children: [
            if (state == 'new')
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _run(
                    context,
                    () => vm.runAction('assign'),
                    'Assigned to you',
                  ),
                  child: const Text('Assign to me'),
                ),
              ),
            if (state == 'new') const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                onPressed: () async {
                  if (!await confirmDialog(
                    context,
                    'Confirm inspection? The customer will see the final price.',
                  )) {
                    return;
                  }
                  if (!context.mounted) return;
                  await _run(
                    context,
                    vm.saveAndConfirmInspection,
                    'Inspection confirmed',
                  );
                },
                child: const Text('Confirm inspection'),
              ),
            ),
          ],
        );
      case 'inspected':
        return FilledButton(
          onPressed: () async {
            if (!await confirmDialog(
              context,
              'Buy this device for ${inr(o['final_price'] as num?)}? A purchase order is created.',
            )) {
              return;
            }
            if (!context.mounted) return;
            await _run(
              context,
              () => vm.runAction('purchase'),
              'Device collected',
            );
          },
          child: Text('Buy device · ${inr(o['final_price'] as num?)}'),
        );
      case 'purchased':
        return FilledButton(
          onPressed: () async {
            String? ref;
            if (o['payout_method'] != 'cash') {
              ref = await askText(
                context,
                'UPI / UTR reference',
                hint: 'Transaction reference',
              );
              if (ref == null || ref.isEmpty || !context.mounted) return;
            }
            await _run(
              context,
              () => vm.runAction('paid', {'payout_reference': ref}),
              'Marked as paid',
            );
          },
          child: Text('Mark paid · ${inr(o['final_price'] as num?)}'),
        );
      default:
        return OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: Text('${o['state_label']} - back to jobs'),
        );
    }
  }
}
