import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/colors/app_colors.dart';

/// Seller dashboard shown at the top of the Marketplace Profile ("My ads") screen:
/// Avatar + Create listing CTA, Overview cards, and Performance cards.
class MarketProfileDashboard extends StatelessWidget {
  final Map<String, dynamic>? user;
  final Map<String, dynamic>? summary;
  final VoidCallback onCreateListing;
  final VoidCallback onOpenChats;
  final VoidCallback? onTapActiveListings;

  const MarketProfileDashboard({
    super.key,
    required this.user,
    required this.summary,
    required this.onCreateListing,
    required this.onOpenChats,
    this.onTapActiveListings,
  });

  int _num(String key) {
    final v = summary?[key];
    if (v is int) return v;
    if (v is num) return v.toInt();
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final name = '${user?['name'] ?? ''}'.trim();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.surfaceDeep,
              child: initial != null
                  ? Text(
                      initial,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    )
                  : const Icon(
                      Icons.person,
                      color: AppColors.textSecondary,
                      size: 24,
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: () {
                  AppHaptics.tap();
                  onCreateListing();
                },
                icon: const Icon(Icons.add, size: 20),
                label: const Text(
                  'Create listing',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const Text(
          'Overview',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                value: _num('chats_to_answer'),
                label: 'Chats to answer',
                icon: Icons.chat_bubble_outline_rounded,
                onTap: onOpenChats,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricCard(
                value: _num('active_listings'),
                label: 'Active listings',
                icon: Icons.local_offer_outlined,
                onTap: onTapActiveListings,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                value: _num('listings_to_renew'),
                label: 'Listings to renew',
                icon: Icons.arrow_circle_up_outlined,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(child: SizedBox.shrink()),
          ],
        ),
        const SizedBox(height: 22),
        const Text(
          'Performance',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                value: _num('clicks_on_listings'),
                label: 'Clicks on listings',
                subtitle: 'Total views',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricCard(
                value: _num('contact_taps'),
                label: 'Contact taps',
                subtitle: 'Phone & WhatsApp',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                value: _num('saved_count'),
                label: 'Saved by buyers',
                subtitle: 'Total favourites',
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(child: SizedBox.shrink()),
          ],
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final int value;
  final String label;
  final String? subtitle;
  final IconData? icon;
  final VoidCallback? onTap;

  const _MetricCard({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                AppHaptics.tap();
                onTap!();
              },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$value',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (icon != null) ...[
                const SizedBox(width: 8),
                Icon(icon, size: 22, color: AppColors.textPrimary),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
