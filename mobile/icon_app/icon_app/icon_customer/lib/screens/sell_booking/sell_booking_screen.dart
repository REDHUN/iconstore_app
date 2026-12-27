import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/booking_fields.dart';
import '../../common/widgets/common.dart';
import '../../core/format.dart';
import '../../state/auth_state.dart';
import '../../theme/theme.dart';
import '../repair_landing/widgets/repair_step_page.dart';
import '../sell_request_detail/sell_request_detail_screen.dart';
import '../sell_start/widgets/sell_bar.dart';
import '../sell_start/widgets/sell_brand_page.dart' show SellHeading;
import 'sell_booking_view_model.dart';
import 'widgets/sell_field.dart';
import 'widgets/sell_when.dart';
import 'widgets/sell_where.dart';

class SellBookingScreen extends StatelessWidget {
  final Map<String, dynamic> variant;
  final Map<String, dynamic> quote;
  final List<int> optionIds;

  /// Which slots are over depends on it.
  final DateTime Function() clock;

  const SellBookingScreen({
    super.key,
    required this.variant,
    required this.quote,
    required this.optionIds,
    this.clock = DateTime.now,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => SellBookingViewModel(
        authState: c.read<AuthState>(),
        variant: variant,
        optionIds: optionIds,
        clock: clock,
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
  Widget build(BuildContext context) => Consumer<SellBookingViewModel>(
    builder: (context, vm, _) {
      final sides = RepairStepPage.sides(context);
      Widget sided(Widget child) => Padding(padding: sides, child: child);

      return RepairStepPage(
        title: 'Book pickup',
        step: 4,
        steps: AppSell.steps,
        label: 'Get paid',
        bar: SellBar(
          label: vm.busy
              ? 'Booking...'
              : 'Confirm & sell for ${inr(widget.quotePrice)}',
          onPressed: vm.busy ? null : _submit,
        ),
        child: Form(
          key: _form,
          // Not a list that builds what is seen: a field that is not there
          // cannot be checked.
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.only(
              top: AppSell.pageTop,
              bottom: AppSell.pageFoot + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                sided(SellModes(mode: vm.mode, onMode: vm.setMode)),
                if (vm.mode == 'pickup') ...[
                  sided(const SellHeading('Address')),
                  sided(
                    AddressFields(
                      street: vm.streetController,
                      street2: vm.street2Controller,
                      city: vm.cityController,
                      zip: vm.zipController,
                      field: SellField.address,
                      gap: AppSell.fieldGap,
                      stacked:
                          MediaQuery.textScalerOf(context).scale(1) >
                          AppSell.roomyScale,
                    ),
                  ),
                  sided(const SellHeading('Date')),
                  SellDays(
                    date: vm.date,
                    now: vm.now,
                    onDate: vm.setDate,
                    sides: sides,
                  ),
                  sided(const SellHeading('Time slot')),
                  sided(
                    SellSlots(
                      date: vm.date,
                      slot: vm.slot,
                      now: vm.now,
                      onSlot: vm.setSlot,
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: AppSell.storesTop),
                  sided(
                    SellStores(selected: vm.storeId, onChanged: vm.setStoreId),
                  ),
                ],
                sided(const SellHeading('Get paid via')),
                sided(SellPayouts(payout: vm.payout, onPayout: vm.setPayout)),
                if (vm.payout == 'upi') ...[
                  const SizedBox(height: AppSell.fieldGap),
                  sided(
                    SellField(
                      label: 'UPI ID (optional), e.g. name@okbank',
                      controller: vm.upiController,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}
