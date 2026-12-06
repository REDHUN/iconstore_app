import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../common/widgets/request_widgets.dart';
import '../../../core/format.dart';

/// Summary card for a store order showing line items, tax breakdown, payment status, and address.
class OrderDetailCard extends StatelessWidget {
  final Map<String, dynamic> order;

  const OrderDetailCard({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final lines = (order['lines'] as List?) ?? const [];
    final paymentLabel = switch (order['payment_status']) {
      'paid' => 'Paid',
      'cod' => 'Cash on delivery',
      _ => 'Pending',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${order['name'] ?? ''}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                StatusChip(
                  '${order['state'] ?? ''}',
                  order['state_label']?.toString(),
                ),
              ],
            ),
            const Divider(height: 24),
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 50,
                      child: NetImage(line['image']?.toString(), height: 50),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${line['name']}\nQty ${(line['qty'] as num).toInt()}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    Text(inr((line['subtotal'] as num?) ?? 0)),
                  ],
                ),
              ),
            const Divider(),
            PriceRow('Subtotal', (order['amount_untaxed'] as num?) ?? 0),
            PriceRow('Taxes', (order['amount_tax'] as num?) ?? 0),
            PriceRow('Total', (order['amount_total'] as num?) ?? 0, bold: true),
            const SizedBox(height: 8),
            DetailInfoRow('Payment', paymentLabel),
            DetailInfoRow(
              'Deliver to',
              formatRequestAddress(order['delivery_address'] as Map?),
            ),
          ],
        ),
      ),
    );
  }
}
