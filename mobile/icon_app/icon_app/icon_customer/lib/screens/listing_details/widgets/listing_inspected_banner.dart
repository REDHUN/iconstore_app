import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../theme/theme.dart';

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
        color: context.colors.mainBlock,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.verified_rounded,
            size: 20,
            color: context.colors.markOn(context.colors.mainBlock),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'iCON inspected',
                  style: TextStyle(
                    color: context.colors.textOnInverse,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  note?.isNotEmpty == true
                      ? note!
                      : 'A member of iCON staff has seen this phone and confirmed it matches the ad.',
                  style: TextStyle(
                    color: context.colors.textOnInverseMuted,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
                if (on != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Checked on ${niceDate(on)}',
                      style: TextStyle(
                        color: context.colors.textOnInverseMuted,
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
