import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/format.dart';

/// Repair job summary card showing parts, collection amount, schedule, IMEI, and customer notes.
class StaffRepairDetailCard extends StatelessWidget {
  final Map<String, dynamic> booking;

  const StaffRepairDetailCard({super.key, required this.booking});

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
                SizedBox(
                  width: 60,
                  child: NetImage(booking['image']?.toString(), height: 60),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${booking['device'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                StatusChip(
                  '${booking['state'] ?? ''}',
                  booking['state_label']?.toString(),
                ),
              ],
            ),
            const Divider(height: 24),
            for (final l in lines)
              PriceRow(
                '${l['issue']}  (${l['warranty_months']}M)',
                (l['price'] as num?) ?? 0,
              ),
            const Divider(),
            PriceRow(
              'Collect from customer',
              (booking['amount_total'] as num?) ?? 0,
              bold: true,
            ),
            const SizedBox(height: 6),
            Text(
              '${booking['service_mode_label']} · ${niceDate(booking['booking_date']?.toString())} · ${booking['booking_slot_label'] ?? ''}',
            ),
            if (booking['imei'] is String) Text('IMEI: ${booking['imei']}'),
            if (booking['customer_note'] is String)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Customer: "${booking['customer_note']}"',
                  style: const TextStyle(fontStyle: FontStyle.italic),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
