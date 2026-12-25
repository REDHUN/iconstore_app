import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/colors/legacy_colors.dart';
import '../../../core/format.dart';

/// Device header, pricing summary, inspection checklist card, and workflow action bar for [PickupScreen].
class PickupDeviceCard extends StatelessWidget {
  final Map<String, dynamic> order;

  const PickupDeviceCard({super.key, required this.order});

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: NetImage(order['image']?.toString(), height: 64),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${order['device'] ?? ''}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                StatusChip(
                  '${order['state'] ?? ''}',
                  order['state_label']?.toString(),
                ),
                const SizedBox(height: 4),
                Text(
                  order['service_mode'] == 'store'
                      ? 'Store drop-off'
                      : '${niceDate(order['pickup_date']?.toString())} · ${order['pickup_slot_label'] ?? ''}',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class PickupPriceCard extends StatelessWidget {
  final Map<String, dynamic> order;
  final bool editable;

  const PickupPriceCard({
    super.key,
    required this.order,
    required this.editable,
  });

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          PriceRow('Quoted to customer', (order['quoted_price'] as num?) ?? 0),
          if (editable)
            PriceRow(
              'Price after inspection',
              (order['inspection_price'] as num?) ?? 0,
              bold: true,
              color: LegacyColors.accent,
            ),
          if ((order['final_price'] ?? 0) > 0)
            PriceRow(
              'Final price',
              order['final_price'] as num,
              bold: true,
              color: LegacyColors.success,
            ),
          if (order['payout_method'] is String)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Payout: ${order['payout_method'].toString().toUpperCase()} ${order['upi_id'] is String ? order['upi_id'] : ''}',
                style: const TextStyle(color: LegacyColors.textSecondary),
              ),
            ),
        ],
      ),
    ),
  );
}

class PickupInspectionQuestionCard extends StatelessWidget {
  final Map<String, dynamic> question;
  final bool editable;
  final int? selectedSingleId;
  final Set<int> selectedMultiIds;
  final void Function(bool single, int qId, int optId) onSelect;

  const PickupInspectionQuestionCard({
    super.key,
    required this.question,
    required this.editable,
    required this.selectedSingleId,
    required this.selectedMultiIds,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isSingle = question['type'] == 'single';
    final qId = question['id'] as int;
    final options = (question['options'] as List?) ?? const [];

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${question['question']}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final opt in options)
                  FilterChip(
                    label: Text(
                      '${opt['name']}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    selected: isSingle
                        ? selectedSingleId == opt['id']
                        : selectedMultiIds.contains(opt['id']),
                    onSelected: !editable
                        ? null
                        : (_) => onSelect(isSingle, qId, opt['id'] as int),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
