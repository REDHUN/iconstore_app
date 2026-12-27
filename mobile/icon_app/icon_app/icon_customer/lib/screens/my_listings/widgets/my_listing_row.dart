import 'package:flutter/material.dart';

import '../../../common/widgets/marketplace_widgets.dart';
import '../../../core/format.dart';
import '../../../theme/theme.dart';

/// Row card displaying one of the user's own marketplace listings with status badge.
class MyListingRow extends StatelessWidget {
  final Map<String, dynamic> listing;
  final VoidCallback onTap;
  final VoidCallback? onRenew;
  final VoidCallback? onMarkSold;
  final VoidCallback? onRelist;

  const MyListingRow({
    super.key,
    required this.listing,
    required this.onTap,
    this.onRenew,
    this.onMarkSold,
    this.onRelist,
  });

  @override
  Widget build(BuildContext context) {
    final state = '${listing['state']}';
    final (bg, fg) = switch (state) {
      'active' => (context.colors.successWash, context.colors.success),
      'sold' => (
        context.colors.textPrimary,
        context.colors.markOn(context.colors.textPrimary),
      ),
      _ => (context.colors.dangerWash, context.colors.danger),
    };

    return Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: context.colors.borderHairline),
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
                            style: TextStyle(
                              fontSize: 12,
                              color: context.colors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if ((state == 'active' &&
                            (listing['needs_renewal'] == true &&
                                    onRenew != null ||
                                onMarkSold != null)) ||
                        (state == 'sold' && onRelist != null)) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (state == 'active' &&
                              listing['needs_renewal'] == true &&
                              onRenew != null)
                            _QuickActionPill(
                              label: 'Renew',
                              icon: Icons.autorenew_rounded,
                              bg: context.colors.surfaceSelected,
                              fg: context.colors.warning,
                              onTap: onRenew!,
                            ),
                          if (state == 'active' && onMarkSold != null)
                            _QuickActionPill(
                              label: 'Mark sold',
                              icon: Icons.check_circle_outline_rounded,
                              bg: context.colors.surfaceSelected,
                              fg: context.colors.mainInk,
                              onTap: onMarkSold!,
                            ),
                          if (state == 'sold' && onRelist != null)
                            _QuickActionPill(
                              label: 'Relist',
                              icon: Icons.refresh_rounded,
                              bg: context.colors.surfaceSelected,
                              fg: context.colors.mainInk,
                              onTap: onRelist!,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: context.colors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  const _QuickActionPill({
    required this.label,
    required this.icon,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: fg),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
