import 'package:flutter/material.dart';

import '../../../core/colors/app_colors.dart';
import '../../../core/format.dart';

/// Dark green seller identity card and buyer safety reminder box.
class ListingSellerCard extends StatelessWidget {
  final Map<String, dynamic> listing;

  const ListingSellerCard({super.key, required this.listing});

  @override
  Widget build(BuildContext context) {
    final s = listing['seller'] as Map;
    final name = '${s['name'] ?? 'Seller'}'.trim();
    final active = s['active_listings'] ?? 0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primarySoftDark,
              shape: BoxShape.circle,
            ),
            child: Text(
              name.isEmpty ? '?' : name[0].toUpperCase(),
              style: const TextStyle(
                color: AppColors.accent,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing['is_mine'] == true ? 'You' : name,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'On iCON since ${monthYear(s['member_since'] as String?)} · $active active ${active == 1 ? 'ad' : 'ads'}',
                  style: const TextStyle(
                    color: AppColors.mutedOnDark,
                    fontSize: 12.5,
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

class ListingSafetyBox extends StatelessWidget {
  const ListingSafetyBox({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surfaceDeep,
      borderRadius: BorderRadius.circular(16),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.verified_user_outlined, size: 18, color: AppColors.success),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            'Meet in a public place and check the phone before paying. Never pay in advance. '
            'Ask for the bill and check the IMEI (dial *#06#) matches the box.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    ),
  );
}
