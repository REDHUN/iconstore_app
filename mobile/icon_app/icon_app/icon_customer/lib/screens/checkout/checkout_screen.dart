import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_success_view.dart';
import '../../common/widgets/booking_fields.dart';
import '../../common/widgets/common.dart';
import '../../core/design.dart';
import '../../core/format.dart';
import '../../repositories/payment_repository.dart';
import '../../state/auth_state.dart';
import '../../state/cart_state.dart';
import '../../ui/components/app_feedback.dart';
import '../order_detail/order_detail_screen.dart';
import 'checkout_view_model.dart';

class CheckoutScreen extends StatelessWidget {
  const CheckoutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) =>
          CheckoutViewModel(c.read<CartState>(), c.read<AuthState>()),
      child: const _CheckoutView(),
    );
  }
}

class _CheckoutView extends StatefulWidget {
  const _CheckoutView();

  @override
  State<_CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends State<_CheckoutView> {
  final _form = GlobalKey<FormState>();

  Future<void> _place() async {
    if (!_form.currentState!.validate()) return;
    final vm = context.read<CheckoutViewModel>();
    final res = await vm.placeOrder();
    if (res.error != null) {
      if (mounted) showMessage(context, res.error!);
      return;
    }
    final order = res.order!;
    final paymentMode = vm.paymentMethod;
    // Online orders are paid here, in Razorpay's own sheet, before the buyer
    // ever sees a confirmation. A sheet that is closed or that fails leaves
    // the order placed and awaiting payment — it is never lost, and the
    // order screen can take the payment later.
    var paid = false;
    var paymentFailed = false;
    String? paymentNote;
    final orderId = order['id'] as int?;
    if (paymentMode == 'online' && orderId != null) {
      final outcome = await vm.payForOrder(orderId);
      switch (outcome) {
        case OrderPaymentPaid():
          paid = true;
        case OrderPaymentStopped(:final message):
          paymentNote = message;
        case OrderPaymentFailed(:final error):
          // The reason is worth seeing — an unverified payment especially,
          // since it names the payment id to quote us. It is carried into
          // the single note shown on the order screen below rather than
          // flashed here on a screen that is about to be torn down.
          paymentNote = '$error';
          paymentFailed = true;
      }
    }
    if (!mounted) return;
    // The messenger is read before the route stack is torn down, so the note
    // can still be shown on whatever screen comes next.
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).popUntil((r) => r.isFirst);

    // An online order that was not paid for has nothing to celebrate. A
    // drawn tick and "Order placed" read as a receipt, and the buyer who
    // closed the sheet walks away believing they have paid. They go to the
    // order instead, where the banner says the payment is still pending and
    // the button to pay is right there.
    if (paymentMode == 'online' && !paid) {
      if (orderId != null) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => OrderDetail(id: orderId)),
        );
      }
      showAppMessage(
        messenger,
        kind: paymentFailed ? MessageKind.problem : MessageKind.note,
        text:
            '${paymentNote ?? 'Payment not completed.'} '
            'Your order is saved — pay for it here when you are ready.',
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => AnimatedSuccessView(
          kind: SuccessKind.order,
          title: paid ? 'Payment received' : 'Order placed',
          message: paid
              ? 'Thank you. Your phone is reserved and on its way.'
              : 'Thank you. Pay on delivery when your phone arrives.',
          summary: [
            ('Order', '${order['name'] ?? '#${order['id']}'}'),
            ('Items', '${res.count}'),
            ('Total', inr(res.total)),
            ('Payment', paid ? 'Paid online' : 'Cash on delivery'),
          ],
          primaryLabel: 'Track order',
          onPrimary: () => Navigator.pushReplacement(
            ctx,
            MaterialPageRoute(
              builder: (_) =>
                  OrderDetail(id: order['id'] as int, justPlaced: true),
            ),
          ),
          secondaryLabel: 'Back to store',
          onSecondary: () => Navigator.pop(ctx),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.read<CheckoutViewModel>();
    final cartSummary = context.select<CartState, CheckoutTotals>(
      (c) => (c.total, c.exchangeCredit, c.netTotal, c.exchange?.deviceName),
    );
    // Once Place order has been pressed the rows show what was submitted. The
    // bag is emptied as soon as the server accepts the order, while this
    // screen is still up — behind Razorpay's sheet for an online order — and
    // following it there printed a ₹0 total under "Placing order...".
    final placed = context.select<CheckoutViewModel, CheckoutTotals?>(
      (m) => m.placedTotals,
    );
    final (total, exchangeCredit, netTotal, exchangeDevice) =
        placed ?? cartSummary;
    final d = IconDesign.of(context);

    return Scaffold(
      backgroundColor: d.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader('Checkout', back: true),
          Expanded(
            child: Form(
              key: _form,
              child: ListView(
                padding: IconSpace.listPad,
                children: [
                  const GroupLabel('Delivery address'),
                  AddressFields(
                    street: vm.streetController,
                    street2: vm.street2Controller,
                    city: vm.cityController,
                    zip: vm.zipController,
                  ),
                  const SizedBox(height: IconSpace.xxl),
                  const GroupLabel('Payment'),
                  Selector<CheckoutViewModel, String>(
                    selector: (_, m) => m.paymentMethod,
                    builder: (_, payment, _) => Column(
                      children: [
                        SelectTile(
                          icon: Icons.qr_code,
                          title: 'Pay online',
                          subtitle: 'UPI, cards, net banking, EMI (Razorpay)',
                          selected: payment == 'online',
                          onTap: () => vm.setPaymentMethod('online'),
                        ),
                        const SizedBox(height: IconSpace.sm),
                        SelectTile(
                          icon: Icons.payments_outlined,
                          title: 'Cash on delivery',
                          subtitle: 'Pay when you receive the phone',
                          selected: payment == 'cod',
                          onTap: () => vm.setPaymentMethod('cod'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: IconSpace.xl),
                  if (exchangeCredit > 0) ...[
                    PriceRow('Items total', total),
                    PriceRow(
                      'Exchange (${exchangeDevice ?? 'Trade-in'})',
                      -exchangeCredit,
                    ),
                    const SizedBox(height: IconSpace.xs),
                  ],
                  PriceRow('Order total', netTotal, bold: true),
                  Text(
                    'Taxes and delivery are calculated on the order.',
                    style: context.iconType.caption.copyWith(
                      fontSize: 12,
                      color: d.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomAction(
        child: Selector<CheckoutViewModel, bool>(
          selector: (_, m) => m.busy,
          builder: (_, busy, _) => FilledButton(
            onPressed: busy ? null : _place,
            child: Text(busy ? 'Placing order…' : 'Place order'),
          ),
        ),
      ),
    );
  }
}
