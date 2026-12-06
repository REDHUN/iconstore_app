import 'package:flutter/material.dart';

import '../../../common/widgets/marketplace_widgets.dart';
import '../../../core/colors/app_colors.dart';
import '../../../core/format.dart';

/// Row card displaying one of the user's own marketplace listings with status badge.
class MyListingRow extends StatelessWidget {
  final Map<String, dynamic> listing;
  final VoidCallback onTap;

  const MyListingRow({super.key, required this.listing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final state = '${listing['state']}';
    final (bg, fg) = switch (state) {
      'active' => (AppColors.successSoft, AppColors.success),
      'sold' => (AppColors.textPrimary, AppColors.accent),
      _ => (AppColors.errorSoft, AppColors.error),
    };

    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              SizedBox(
                width: 76,
                height: 76,
                child: ListingPhoto(listing['image'] as String?),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${listing['title']}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (listing['is_inspected'] == true)
                          const InspectedBadge(),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      inr(listing['price'] as num?),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '${listing['state_label']}',
                            style: TextStyle(
                              color: fg,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            timeAgo(listing['published_at'] as String?),
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
