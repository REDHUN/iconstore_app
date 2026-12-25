import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/booking_fields.dart';
import '../../common/widgets/common.dart';
import '../../core/format.dart';
import '../../state/auth_state.dart';
import '../sell_request_detail/sell_request_detail_screen.dart';
import 'sell_booking_view_model.dart';

class SellBookingScreen extends StatelessWidget {
  final Map<String, dynamic> variant;
  final Map<String, dynamic> quote;
  final List<int> optionIds;

  const SellBookingScreen({
    super.key,
    required this.variant,
    required this.quote,
    required this.optionIds,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => SellBookingViewModel(
        authState: c.read<AuthState>(),
        variant: variant,
        optionIds: optionIds,
      ),
      child: _SellBookingView(quotePrice: (quote['price'] as num?) ?? 0),
    );
  }
}

class _SellBookingView extends StatefulWidget {
  final num quotePrice;

  const _SellBookingView({required this.quotePrice});

  @override
  State<_SellBookingView> createState() => _SellBookingViewState();
}

class _SellBookingViewState extends State<_SellBookingView> {
  final _form = GlobalKey<FormState>();

  Future<void> _submit() async {
    final vm = context.read<SellBookingViewModel>();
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
    if (res.request == null) return;
    final id = res.request!['id'] as int;
    Navigator.of(context).popUntil((r) => r.isFirst);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SellRequestDetail(id: id, justBooked: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SellBookingViewModel>(
      builder: (context, vm, _) => Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeader(
              'Book pickup',
              eyebrow: 'Step 4 of 4',
              back: true,
              navy: true,
              bottom: StepProgress(labels: StepProgress.sell, currentIndex: 3),
            ),
            Expanded(
              child: Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  children: [
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'pickup',
                          icon: Icon(Icons.local_shipping_outlined),
                          label: Text('Doorstep pickup'),
                        ),
                        ButtonSegment(
                          value: 'store',
                          icon: Icon(Icons.store_outlined),
                          label: Text('Drop at store'),
                        ),
                      ],
                      selected: {vm.mode},
                      onSelectionChanged: (v) => vm.setMode(v.first),
                    ),
                    const SizedBox(height: 18),
                    if (vm.mode == 'pickup') ...[
                      AddressFields(
                        street: vm.streetController,
                        street2: vm.street2Controller,
                        city: vm.cityController,
                        zip: vm.zipController,
                      ),
                      const SizedBox(height: 16),
                      DateSlotPicker(
                        date: vm.date,
                        slot: vm.slot,
                        onDate: vm.setDate,
                        onSlot: vm.setSlot,
                      ),
                    ] else
                      StorePicker(
                        service: 'sell',
                        selected: vm.storeId,
                        onChanged: vm.setStoreId,
                      ),
                    const SizedBox(height: 22),
                    const GroupLabel('Get paid via'),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final p in const [
                          ('upi', 'UPI'),
                          ('bank', 'Bank'),
                          ('cash', 'Cash'),
                        ])
                          Pill(
                            p.$2,
                            selected: vm.payout == p.$1,
                            onTap: () => vm.setPayout(p.$1),
                          ),
                      ],
                    ),
                    if (vm.payout == 'upi') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: vm.upiController,
                        decoration: const InputDecoration(
                          labelText: 'UPI ID (optional), e.g. name@okbank',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: BottomAction(
          child: FilledButton(
            onPressed: vm.busy ? null : _submit,
            child: Text(
              vm.busy
                  ? 'Booking...'
                  : 'Confirm & sell for ${inr(widget.quotePrice)}',
            ),
          ),
        ),
      ),
    );
  }
}
