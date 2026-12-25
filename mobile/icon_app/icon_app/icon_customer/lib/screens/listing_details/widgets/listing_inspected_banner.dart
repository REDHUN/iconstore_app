import 'package:flutter/material.dart';

import '../../../core/colors/legacy_colors.dart';
import '../../../core/format.dart';

/// Green callout banner explaining that iCON staff inspected the device.
class ListingInspectedBanner extends StatelessWidget {
  final Map<String, dynamic> listing;

  const ListingInspectedBanner({super.key, required this.listing});

  @override
  Widget build(BuildContext context) {
    final note = listing['inspection_note'] as String?;
    final on = listing['inspected_on'] as String?;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LegacyColors.primary,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.verified_rounded,
            size: 20,
            color: LegacyColors.accent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'iCON inspected',
                  style: TextStyle(
                    color: LegacyColors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  note?.isNotEmpty == true
                      ? note!
                      : 'A member of iCON staff has seen this phone and confirmed it matches the ad.',
                  style: const TextStyle(
                    color: LegacyColors.mutedOnDark,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
                if (on != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Checked on ${niceDate(on)}',
                      style: const TextStyle(
                        color: LegacyColors.mutedOnDark,
                        fontSize: 11,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
