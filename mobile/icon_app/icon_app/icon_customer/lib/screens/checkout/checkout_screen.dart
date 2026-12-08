import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../common/widgets/animations/animated_success_view.dart';
import '../../common/widgets/booking_fields.dart';
import '../../common/widgets/common.dart';
import '../../core/design.dart';
import '../../core/format.dart';
import '../../state/auth_state.dart';
import '../../state/cart_state.dart';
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
    if (vm.paymentMethod == 'online' && order['pay_url'] != null) {
      await launchUrl(
        Uri.parse('${order['pay_url']}'),
        mode: LaunchMode.externalApplication,
      );
    }
    if (!mounted) return;
    final paymentMode = vm.paymentMethod;
    Navigator.of(context).popUntil((r) => r.isFirst);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => AnimatedSuccessView(
          kind: SuccessKind.order,
          title: 'Order placed',
          message: paymentMode == 'online'
              ? 'Thank you. We will confirm as soon as the payment settles.'
              : 'Thank you. Pay on delivery when your phone arrives.',
          summary: [
            ('Order', '#${order['id']}'),
            ('Items', '${res.count}'),
            ('Total', inr(res.total)),
            (
              'Payment',
              paymentMode == 'online' ? 'Online' : 'Cash on delivery',
            ),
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
    final cartSummary = context.select<
      CartState,
      (double, double, double, String?)
    >((c) => (c.total, c.exchangeCredit, c.netTotal, c.exchange?.deviceName));
    final total = cartSummary.$1;
    final exchangeCredit = cartSummary.$2;
    final netTotal = cartSummary.$3;
    final exchangeDevice = cartSummary.$4;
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
                    style: IconType.caption.copyWith(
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
