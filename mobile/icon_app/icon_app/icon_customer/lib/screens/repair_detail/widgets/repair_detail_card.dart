import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../common/widgets/request_widgets.dart';
import '../../../core/format.dart';

/// Summary card for a repair booking showing line items, schedule, store/address, and warranty.
class RepairDetailCard extends StatelessWidget {
  final Map<String, dynamic> booking;

  const RepairDetailCard({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    final lines = (booking['lines'] as List?) ?? const [];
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
                    '${booking['name'] ?? ''}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                StatusChip(
                  '${booking['state'] ?? ''}',
                  booking['state_label']?.toString(),
                ),
              ],
            ),
            const Divider(height: 24),
            Text(
              '${booking['device'] ?? ''}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            for (final line in lines)
              PriceRow(
                '${line['issue']}${(line['warranty_months'] ?? 0) > 0 ? '  (${line['warranty_months']}M warranty)' : ''}',
                (line['price'] as num?) ?? 0,
              ),
            const Divider(),
            PriceRow(
              'Total',
              (booking['amount_total'] as num?) ?? 0,
              bold: true,
            ),
            const Divider(height: 24),
            DetailInfoRow(
              '${booking['service_mode_label'] ?? ''}',
              '${niceDate(booking['booking_date']?.toString())}\n${booking['booking_slot_label'] ?? ''}',
            ),
            if (booking['store'] != null)
              DetailInfoRow('Store', booking['store']['name']?.toString())
            else
              DetailInfoRow(
                'Address',
                formatRequestAddress(booking['address'] as Map?),
              ),
            if (booking['technician'] is String)
              DetailInfoRow('Technician', booking['technician'] as String),
            if (booking['warranty_end_date'] is String)
              DetailInfoRow(
                'Warranty until',
                niceDate(booking['warranty_end_date'] as String),
              ),
          ],
        ),
      ),
    );
  }
}
