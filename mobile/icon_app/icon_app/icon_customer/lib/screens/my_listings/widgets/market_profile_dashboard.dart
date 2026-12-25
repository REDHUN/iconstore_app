import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/colors/legacy_colors.dart';
import '../../../theme/app_spacing.dart';

/// Seller hub header + overlapping quick-sell card shown at the top of
/// [MyListingsScreen], with optional overview/performance strip when the
/// seller already has active listings or chats.
class MarketProfileDashboard extends StatelessWidget {
  final Map<String, dynamic>? user;
  final Map<String, dynamic>? summary;
  final bool showBack;
  final VoidCallback onCreateListing;
  final VoidCallback onOpenChats;
  final VoidCallback onSellToIcon;
  final VoidCallback? onTapActiveListings;
  final VoidCallback? onTapRenew;

  const MarketProfileDashboard({
    super.key,
    required this.user,
    required this.summary,
    this.showBack = true,
    required this.onCreateListing,
    required this.onOpenChats,
    required this.onSellToIcon,
    this.onTapActiveListings,
    this.onTapRenew,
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
    final displayName = name.isNotEmpty ? name : 'Marketplace seller';
    final phoneVerified =
        user?['phone_verified'] == true ||
        '${user?['phone'] ?? ''}'.trim().isNotEmpty;
    final activeCount = _num('active_listings');
    final chatsCount = _num('chats_to_answer');
    final renewCount = _num('listings_to_renew');
    final hasActivity =
        activeCount > 0 ||
        chatsCount > 0 ||
        renewCount > 0 ||
        _num('clicks_on_listings') > 0;
    final topPad = MediaQuery.paddingOf(context).top;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Lime-green Seller hub header + overlapping white quick-sell card.
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.page,
                topPad + 10,
                AppSpacing.page,
                62,
              ),
              decoration: const BoxDecoration(
                color: LegacyColors.accent,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      if (showBack)
                        _HeaderCircleButton(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Back',
                          onTap: () => Navigator.maybePop(context),
                        )
                      else
                        const SizedBox(width: 40, height: 40),
                      const Expanded(
                        child: Text(
                          'Seller hub',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: LegacyColors.onAccent,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      _HeaderCircleButton(
                        icon: Icons.chat_bubble_outline_rounded,
                        tooltip: 'Chats',
                        badge: chatsCount,
                        onTap: onOpenChats,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: LegacyColors.primary,
                        ),
                        alignment: Alignment.center,
                        child: initial != null
                            ? Text(
                                initial,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: LegacyColors.accent,
                                ),
                              )
                            : const Icon(
                                Icons.person_outline_rounded,
                                color: LegacyColors.accent,
                                size: 26,
                              ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: LegacyColors.onAccent,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                if (phoneVerified)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: LegacyColors.primary,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.check_rounded,
                                          size: 12,
                                          color: LegacyColors.white,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'Phone verified',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: LegacyColors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: LegacyColors.white.withValues(
                                      alpha: 0.48,
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    activeCount == 0
                                        ? 'New seller'
                                        : '$activeCount active',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: LegacyColors.onAccent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.only(
                top: topPad + 132,
                left: AppSpacing.page,
                right: AppSpacing.page,
              ),
              child: _QuickSellCard(
                onCreateListing: onCreateListing,
                onSellToIcon: onSellToIcon,
              ),
            ),
          ],
        ),
        if (hasActivity) ...[
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _OverviewTile(
                        value: chatsCount,
                        label: 'Chats to\nanswer',
                        icon: Icons.chat_bubble_outline_rounded,
                        iconBg: LegacyColors.pastelMint,
                        iconColor: LegacyColors.primary,
                        highlightDot: chatsCount > 0,
                        onTap: onOpenChats,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _OverviewTile(
                        value: activeCount,
                        label: 'Active\nlistings',
                        icon: Icons.local_offer_outlined,
                        iconBg: LegacyColors.pastelBlue,
                        iconColor: LegacyColors.primary,
                        onTap: onTapActiveListings,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _OverviewTile(
                        value: renewCount,
                        label: 'Listings\nto renew',
                        icon: Icons.autorenew_rounded,
                        iconBg: LegacyColors.pastelPeach,
                        iconColor: LegacyColors.warning,
                        highlightDot: renewCount > 0,
                        onTap: onTapRenew,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _PerformanceStrip(
                  clicks: _num('clicks_on_listings'),
                  contactTaps: _num('contact_taps'),
                  savedCount: _num('saved_count'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final int badge;
  final VoidCallback onTap;

  const _HeaderCircleButton({
    required this.icon,
    required this.tooltip,
    this.badge = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: LegacyColors.white.withValues(alpha: 0.42),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, size: 20, color: LegacyColors.onAccent),
                if (badge > 0)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: LegacyColors.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$badge',
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: LegacyColors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickSellCard extends StatelessWidget {
  final VoidCallback onCreateListing;
  final VoidCallback onSellToIcon;

  const _QuickSellCard({
    required this.onCreateListing,
    required this.onSellToIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: LegacyColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: LegacyColors.border),
        boxShadow: const [
          BoxShadow(
            color: LegacyColors.shadowSubtle,
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'What are you selling?',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: LegacyColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Free to post. Buyers near you can chat with you.',
            style: TextStyle(fontSize: 12.5, color: LegacyColors.textSecondary),
          ),
          const SizedBox(height: 14),
          Material(
            color: LegacyColors.fill,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                AppHaptics.tap();
                onCreateListing();
              },
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                child: Row(
                  children: [
                    Icon(
                      Icons.smartphone_rounded,
                      size: 18,
                      color: LegacyColors.textSecondary,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Your phone model, e.g. iPhone 13',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: LegacyColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    AppHaptics.tap();
                    onCreateListing();
                  },
                  child: Container(
                    height: 68,
                    decoration: BoxDecoration(
                      color: LegacyColors.primary,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.photo_camera_outlined,
                          size: 20,
                          color: LegacyColors.accent,
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Photos',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: LegacyColors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              for (final slot in const ['Front', 'Back', 'Bill']) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      AppHaptics.tap();
                      onCreateListing();
                    },
                    child: Container(
                      height: 68,
                      decoration: BoxDecoration(
                        color: LegacyColors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: LegacyColors.border,
                          width: 1.2,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        slot,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: LegacyColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              AppHaptics.tap();
              onCreateListing();
            },
            style: FilledButton.styleFrom(
              backgroundColor: LegacyColors.primary,
              foregroundColor: LegacyColors.white,
              minimumSize: const Size.fromHeight(48),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Continue',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                SizedBox(width: 6),
                Icon(Icons.arrow_forward_rounded, size: 17),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Material(
            color: LegacyColors.fill,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                AppHaptics.tap();
                onSellToIcon();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: LegacyColors.accent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.bolt_rounded,
                        size: 20,
                        color: LegacyColors.onAccent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Want cash today instead?',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: LegacyColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 1),
                          Text(
                            'Sell to iCON with free pickup',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: LegacyColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: LegacyColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewTile extends StatelessWidget {
  final int value;
  final String label;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final bool highlightDot;
  final VoidCallback? onTap;

  const _OverviewTile({
    required this.value,
    required this.label,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    this.highlightDot = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: LegacyColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: LegacyColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, size: 16, color: iconColor),
                  ),
                  const Spacer(),
                  if (highlightDot)
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: iconColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '$value',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: LegacyColors.textPrimary,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.2,
                  color: LegacyColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PerformanceStrip extends StatelessWidget {
  final int clicks;
  final int contactTaps;
  final int savedCount;

  const _PerformanceStrip({
    required this.clicks,
    required this.contactTaps,
    required this.savedCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: LegacyColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LegacyColors.border),
      ),
      child: Row(
        children: [
          _metric('Views', clicks),
          _divider(),
          _metric('Leads', contactTaps),
          _divider(),
          _metric('Saved', savedCount),
        ],
      ),
    );
  }

  Widget _divider() => Container(
    width: 1,
    height: 26,
    margin: const EdgeInsets.symmetric(horizontal: 10),
    color: LegacyColors.divider,
  );

  Widget _metric(String label, int value) => Expanded(
    child: Column(
      children: [
        Text(
          '$value',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: LegacyColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: LegacyColors.textSecondary,
          ),
        ),
      ],
    ),
  );
}
