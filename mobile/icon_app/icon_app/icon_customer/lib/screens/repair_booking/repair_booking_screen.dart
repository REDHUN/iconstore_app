import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_success_view.dart';
import '../../common/widgets/booking_fields.dart';
import '../../common/widgets/common.dart';
import '../../core/format.dart';
import '../../state/auth_state.dart';
import '../repair_detail/repair_detail_screen.dart';
import '../repair_landing/widgets/repair_place_selector.dart';
import '../repair_landing/widgets/repair_step_progress.dart';
import 'repair_booking_view_model.dart';

class RepairBookingScreen extends StatelessWidget {
  final Map<String, dynamic> model;
  final List<dynamic> prices;
  final List<dynamic> unpricedIssues;
  final String initialMode;
  final String initialNote;
  final int? initialStoreId;

  /// Which slots are over depends on it.
  final DateTime Function() clock;

  const RepairBookingScreen({
    super.key,
    required this.model,
    required this.prices,
    this.unpricedIssues = const [],
    this.initialMode = 'doorstep',
    this.initialNote = '',
    this.initialStoreId,
    this.clock = DateTime.now,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => RepairBookingViewModel(
        authState: c.read<AuthState>(),
        model: model,
        prices: prices,
        unpricedIssues: unpricedIssues,
        initialMode: initialMode,
        initialNote: initialNote,
        initialStoreId: initialStoreId,
        clock: clock,
      ),
      child: const _RepairBookingView(),
    );
  }
}

class _RepairBookingView extends StatefulWidget {
  const _RepairBookingView();

  @override
  State<_RepairBookingView> createState() => _RepairBookingViewState();
}

class _RepairBookingViewState extends State<_RepairBookingView> {
  final _form = GlobalKey<FormState>();

  Future<void> _submit() async {
    final vm = context.read<RepairBookingViewModel>();
    final res = await vm.submit(
      formValid: _form.currentState?.validate() ?? false,
    );
    if (!mounted) return;
    if (res.validationError != null) {
      showMessage(context, res.validationError!);
      return;
    }
    if (res.error != null) {
      showMessage(context, res.error!);
      return;
    }
    if (res.booking == null) return;
    final booked = res.booking!;
    final mode = vm.mode;
    final total = vm.total;
    final deviceName = '${vm.model['name']}';

    Navigator.of(context).popUntil((r) => r.isFirst);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => AnimatedSuccessView(
          kind: SuccessKind.repair,
          title: 'Repair booked',
          message: mode == 'store'
              ? 'See you at the store. We will confirm your slot shortly.'
              : 'We will collect your phone at the time you chose.',
          summary: [
            ('Request', '${booked['name'] ?? '#${booked['id']}'}'),
            ('Device', deviceName),
            ('Service', mode == 'store' ? 'Walk in' : 'Pickup'),
            ('Estimate', inr(total)),
          ],
          primaryLabel: 'View request',
          onPrimary: () => Navigator.pushReplacement(
            ctx,
            MaterialPageRoute(
              builder: (_) =>
                  RepairDetail(id: booked['id'] as int, justBooked: true),
            ),
          ),
          secondaryLabel: 'Done',
          onSecondary: () => Navigator.pop(ctx),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RepairBookingViewModel>(
      builder: (context, vm, _) => Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              'Pick a slot',
              eyebrow: '${vm.model['display_name']}',
              back: true,
            ),
            const RepairStepProgress(
              step: 3,
              totalSteps: 3,
              label: 'Book Slot',
            ),
            Expanded(
              child: Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Column(
                          children: [
                            for (final p in vm.prices)
                              PriceRow(
                                '${p['issue']['name']}',
                                (p['price'] as num?) ?? 0,
                              ),
                            for (final u in vm.unpricedIssues)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 5,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(child: Text('${u['name']}')),
                                    const Text(
                                      'Quote on visit',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            const Divider(),
                            PriceRow(
                              'Total (pay after repair)',
                              vm.total,
                              bold: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Where should we fix it?',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    RepairPlaceSelector(
                      mode: vm.mode,
                      onSelectMode: vm.setMode,
                    ),
                    const SizedBox(height: 16),
                    if (vm.mode != 'store')
                      AddressFields(
                        street: vm.streetController,
                        street2: vm.street2Controller,
                        city: vm.cityController,
                        zip: vm.zipController,
                      )
                    else
                      StorePicker(
                        service: 'repair',
                        selected: vm.storeId,
                        onChanged: vm.setStoreId,
                      ),
                    const SizedBox(height: 16),
                    DateSlotPicker(
                      date: vm.date,
                      slot: vm.slot,
                      onDate: vm.setDate,
                      onSlot: vm.setSlot,
                      now: vm.now,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: vm.noteController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Describe the problem (optional)',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: BottomAction(
          child: FilledButton(
            onPressed: vm.busy ? null : _submit,
            child: Text(vm.busy ? 'Booking...' : 'Book repair'),
          ),
        ),
      ),
    );
  }
}
