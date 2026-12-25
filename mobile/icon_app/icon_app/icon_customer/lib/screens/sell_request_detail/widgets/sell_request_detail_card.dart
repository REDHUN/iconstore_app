import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../common/widgets/request_widgets.dart';
import '../../../core/colors/legacy_colors.dart';
import '../../../core/format.dart';

/// Summary card for a sell request showing pricing, pickup/store info, and payout details.
class SellRequestDetailCard extends StatelessWidget {
  final Map<String, dynamic> request;

  const SellRequestDetailCard({super.key, required this.request});

  @override
  Widget build(BuildContext context) {
    final payoutMethod = (request['payout_method'] ?? '')
        .toString()
        .toUpperCase();
    final upiId = request['upi_id'] is String
        ? request['upi_id'] as String
        : '';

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
                    '${request['name'] ?? ''}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                StatusChip(
                  '${request['state'] ?? ''}',
                  request['state_label']?.toString(),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                SizedBox(
                  width: 60,
                  child: NetImage(request['image']?.toString(), height: 60),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${request['device'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            PriceRow('Quoted price', (request['quoted_price'] as num?) ?? 0),
            if ((request['final_price'] ?? 0) > 0)
              PriceRow(
                'Final price',
                request['final_price'] as num,
                bold: true,
                color: LegacyColors.success,
              ),
            const Divider(height: 24),
            DetailInfoRow(
              request['service_mode'] == 'pickup' ? 'Pickup' : 'Store',
              request['service_mode'] == 'pickup'
                  ? '${niceDate(request['pickup_date']?.toString())}\n${request['pickup_slot_label'] ?? ''}'
                  : request['store']?['name']?.toString(),
            ),
            if (request['service_mode'] == 'pickup')
              DetailInfoRow(
                'Address',
                formatRequestAddress(request['address'] as Map?),
              ),
            DetailInfoRow('Payout', '$payoutMethod $upiId'.trim()),
            if (request['payout_reference'] is String)
              DetailInfoRow(
                'Payment ref',
                request['payout_reference'] as String,
              ),
          ],
        ),
      ),
    );
  }
}
