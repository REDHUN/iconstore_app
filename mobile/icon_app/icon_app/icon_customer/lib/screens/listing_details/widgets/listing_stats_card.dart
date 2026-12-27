import 'package:flutter/material.dart';

import '../../../theme/theme.dart';

/// Performance metrics card (views, saves, contacts) shown only to the ad owner.
class ListingStatsCard extends StatelessWidget {
  final Map<String, dynamic> listing;

  const ListingStatsCard({super.key, required this.listing});

  @override
  Widget build(BuildContext context) {
    Widget stat(String value, String label) => Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              color: context.colors.textSecondary,
            ),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.colors.borderHairline),
      ),
      child: Row(
        children: [
          stat('${listing['view_count'] ?? 0}', 'Views'),
          Container(width: 1, height: 32, color: context.colors.borderHairline),
          stat('${listing['favourite_count'] ?? 0}', 'Saves'),
          Container(width: 1, height: 32, color: context.colors.borderHairline),
          stat('${listing['contact_count'] ?? 0}', 'Contacted'),
        ],
      ),
    );
  }
}
