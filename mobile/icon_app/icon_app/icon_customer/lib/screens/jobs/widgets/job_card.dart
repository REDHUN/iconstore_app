import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/colors/legacy_colors.dart';
import '../../../core/format.dart';

/// List item card rendering either a staff pickup or repair job.
class JobCard extends StatelessWidget {
  final Map<String, dynamic> job;
  final bool isPickup;
  final VoidCallback onTap;

  const JobCard({
    super.key,
    required this.job,
    required this.isPickup,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final when = isPickup
        ? (job['service_mode'] == 'store'
              ? 'Store drop-off'
              : '${niceDate(job['pickup_date']?.toString())} · ${job['pickup_slot_label'] ?? ''}')
        : '${niceDate(job['booking_date']?.toString())} · ${job['booking_slot_label'] ?? ''}';

    final amount = isPickup
        ? (((job['final_price'] ?? 0) > 0
                  ? job['final_price']
                  : job['quoted_price'])
              as num?)
        : (job['amount_total'] as num?);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 56,
                child: NetImage(job['image']?.toString(), height: 56),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${job['name'] ?? ''}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        StatusChip(
                          '${job['state'] ?? ''}',
                          '${job['state_label'] ?? ''}',
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${job['device'] ?? ''}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '${job['customer'] ?? ''} · ${job['city'] is String ? job['city'] : ''}',
                      style: const TextStyle(
                        color: LegacyColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    Text(when, style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                inr(amount ?? 0),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
