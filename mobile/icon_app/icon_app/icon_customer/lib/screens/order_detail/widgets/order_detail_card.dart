import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../common/widgets/common.dart';
import '../../../common/widgets/design/icon_primitives.dart';
import '../../../common/widgets/request_widgets.dart';
import '../../../core/design.dart';
import '../../../core/format.dart';
import '../../../theme/theme.dart';

/// Summary card for a store order showing line items, tax breakdown, payment status, and address.
class OrderDetailCard extends StatelessWidget {
  final Map<String, dynamic> order;

  const OrderDetailCard({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final lines = (order['lines'] as List?) ?? const [];
    final total = (order['amount_total'] as num?) ?? 0;
    final due = (order['amount_due'] as num?) ?? 0;
    final paymentLabel = switch (order['payment_status']) {
      'paid' => 'Paid',
      'cod' => 'Cash on delivery',
      _ => 'Pending',
    };

    final d = IconDesign.of(context);

    return IconCard(
      bouncy: false,
      padding: const EdgeInsets.all(IconSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${order['name'] ?? ''}',
                  style: context.iconType.title.copyWith(fontSize: 16),
                ),
              ),
              const SizedBox(width: IconSpace.sm),
              StatusChip(
                '${order['state'] ?? ''}',
                order['state_label']?.toString(),
              ),
            ],
          ),
          Divider(height: IconSpace.xxl, color: d.divider),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: IconSpace.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The same neutral panel the cart lines and the record
                  // tiles use, so the phone is presented identically
                  // wherever the order appears.
                  SizedBox(
                    width: 48,
                    child: IconImagePanel(
                      height: 52,
                      padding: const EdgeInsets.all(IconSpace.xs),
                      child: NetImage(line['image']?.toString(), height: 44),
                    ),
                  ),
                  const SizedBox(width: IconSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Was one Text with a newline in it, so the name and
                        // the quantity carried the same weight.
                        Text(
                          '${line['name']}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.iconType.product,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Qty ${(line['qty'] as num).toInt()}',
                          style: context.iconType.caption.copyWith(
                            color: d.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: IconSpace.sm),
                  Text(
                    inr((line['subtotal'] as num?) ?? 0),
                    style: context.iconType.body.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          Divider(height: 1, color: d.divider),
          const SizedBox(height: IconSpace.sm),
          PriceRow('Subtotal', (order['amount_untaxed'] as num?) ?? 0),
          if (((order['delivery_fee'] as num?) ?? 0) > 0)
            PriceRow('Delivery', order['delivery_fee'] as num),
          // Without it, the total is less than the phone and nothing says why.
          if (((order['exchange_credit'] as num?) ?? 0) > 0)
            PriceRow(
              'Exchange (${(order['exchange'] as Map?)?['device'] ?? 'Trade-in'})',
              -(order['exchange_credit'] as num),
            ),
          PriceRow('Taxes', (order['amount_tax'] as num?) ?? 0),
          PriceRow('Total', total, bold: true),
          // Part is paid already, and the old phone was not taken for the rest.
          if (order['can_pay'] == true && due > 0 && due < total)
            PriceRow('Left to pay', due, bold: true),
          const SizedBox(height: IconSpace.sm),
          DetailInfoRow('Payment', paymentLabel),
          DetailInfoRow(
            'Deliver to',
            formatRequestAddress(order['delivery_address'] as Map?),
          ),
          for (final shipment in (order['shipments'] as List?) ?? const []) ...[
            DetailInfoRow('Courier', (shipment as Map)['courier'] as String?),
            if (shipment['tracking_number'] case final String number)
              _TrackingNumber(number),
          ],
        ],
      ),
    );
  }
}

/// The number the courier's own page asks for. A press copies it.
class _TrackingNumber extends StatelessWidget {
  final String number;

  const _TrackingNumber(this.number);

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: number));
    if (context.mounted) {
      showMessage(context, 'Tracking number copied', success: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      hint: 'Copies the number',
      child: InkWell(
        onTap: () => _copy(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          child: Row(
            children: [
              Expanded(child: DetailInfoRow('Tracking no.', number)),
              const SizedBox(width: IconSpace.sm),
              Icon(
                Icons.copy_rounded,
                size: IconSize.icon,
                color: context.colors.mainInk,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
