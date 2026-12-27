import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/marketplace_widgets.dart';
import '../../common/widgets/shimmer.dart';
import '../../core/format.dart';
import '../../state/auth_state.dart';
import '../../state/market_state.dart';
import '../../theme/theme.dart';
import '../chat_thread/chat_thread_screen.dart';
import '../login/login_screen.dart';
import '../post_listing/post_listing_screen.dart';
import 'listing_details_view_model.dart';
import 'widgets/listing_action_bars.dart';
import 'widgets/listing_gallery.dart';
import 'widgets/listing_inspected_banner.dart';
import 'widgets/listing_seller_card.dart';
import 'widgets/listing_specs_card.dart';
import 'widgets/listing_stats_card.dart';

class ListingScreen extends StatelessWidget {
  final int listingId;

  const ListingScreen({super.key, required this.listingId});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => ListingDetailsViewModel(
        listingId: listingId,
        marketState: c.read<MarketState>(),
      )..load(),
      child: _ListingView(listingId: listingId),
    );
  }
}

class _ListingView extends StatelessWidget {
  final int listingId;

  const _ListingView({required this.listingId});

  Future<String?> _contactPhone(BuildContext context) async {
    final vm = context.read<ListingDetailsViewModel>();
    if (!context.read<AuthState>().loggedIn) {
      if (!await ensureLoggedIn(context)) return null;
      await vm.load();
    }
    final res = await vm.revealContactPhone();
    if (res.error != null && context.mounted) {
      showMessage(context, res.error!);
      return null;
    }
    return res.phone;
  }

  Future<void> _call(BuildContext context) async {
    final phone = await _contactPhone(context);
    if (phone != null) await launchUrl(Uri.parse('tel:+91$phone'));
  }

  Future<void> _whatsapp(BuildContext context, Map<String, dynamic> l) async {
    final phone = await _contactPhone(context);
    if (phone == null) return;
    final text = Uri.encodeComponent(
      'Hi, I saw your ad "${l['title']}" for ${inr(l['price'] as num?)} on iCON. Is it still available?',
    );
    final ok = await launchUrl(
      Uri.parse('https://wa.me/91$phone?text=$text'),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && context.mounted) {
      showMessage(context, 'WhatsApp is not installed');
    }
  }

  Future<void> _chat(BuildContext context, Map<String, dynamic> l) async {
    await openChatForListing(context, l);
    if (context.mounted) context.read<MarketState>().refreshUnread();
  }

  Future<void> _setState(BuildContext context, String state) async {
    final vm = context.read<ListingDetailsViewModel>();
    final res = await vm.updateStatus(state);
    if (!context.mounted) return;
    if (res.error != null) {
      showMessage(context, res.error!);
      return;
    }
    if (res.removed) {
      showMessage(context, 'Ad removed', success: true);
      Navigator.pop(context, true);
      return;
    }
    showMessage(
      context,
      state == 'sold'
          ? 'Marked as sold. Congratulations!'
          : 'Your ad is live again',
      success: true,
    );
  }

  Future<void> _confirmRemove(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Remove this ad?'),
        content: const Text(
          'Buyers will no longer see it. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(
              'Remove',
              style: TextStyle(color: context.colors.danger),
            ),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) _setState(context, 'removed');
  }

  Future<void> _report(BuildContext context) async {
    if (!await ensureLoggedIn(context) || !context.mounted) return;
    const reasons = [
      'Looks like a fake or stolen phone',
      'Wrong price or details',
      'Seller not responding',
      'Spam or duplicate ad',
    ];
    final reason = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: context.colors.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Report this ad',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                'iCON reviews every report.',
                style: TextStyle(color: context.colors.textSecondary),
              ),
              const SizedBox(height: 14),
              for (final r in reasons)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SelectTile(
                    title: r,
                    selected: false,
                    onTap: () => Navigator.pop(c, r),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (reason == null || !context.mounted) return;
    final err = await context.read<ListingDetailsViewModel>().reportListing(
      reason,
    );
    if (!context.mounted) return;
    if (err != null) {
      showMessage(context, err);
    } else {
      showMessage(context, 'Thanks. We’ll review this ad.', success: true);
    }
  }

  Widget _chip(BuildContext context, IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: context.colors.borderHairline),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: context.colors.textSecondary),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(fontSize: 12.5, color: context.colors.textSecondary),
        ),
      ],
    ),
  );

  Widget _stateBanner(BuildContext context, Map<String, dynamic> l) {
    final sold = l['state'] == 'sold';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: sold ? context.colors.actionPrimary : context.colors.dangerWash,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        sold
            ? 'This phone has been sold.'
            : 'This ad is hidden by iCON. Contact support if you think this is a mistake.',
        style: TextStyle(
          fontSize: 13,
          color: sold
              ? context.colors.markOn(context.colors.actionPrimary)
              : context.colors.danger,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ListingDetailsViewModel>(
      builder: (context, vm, _) {
        final l = vm.listing;
        return Scaffold(
          body: l == null
              ? SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        child: CircleIconButton(
                          Icons.arrow_back,
                          tooltip: 'Back',
                          onTap: () => Navigator.maybePop(context),
                        ),
                      ),
                      Expanded(
                        child: vm.error == null
                            ? const SingleChildScrollView(
                                child: ShimmerDetail(),
                              )
                            : Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Text(
                                    '${vm.error}',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: vm.load,
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      ListingGallery(
                        listingId: listingId,
                        listing: l,
                        activeIndex: vm.photoIndex,
                        onPageChanged: vm.setPhotoIndex,
                        onReport: () => _report(context),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (l['state'] != 'active') ...[
                              _stateBanner(context, l),
                              const SizedBox(height: 14),
                            ],
                            if (l['is_inspected'] == true) ...[
                              ListingInspectedBanner(listing: l),
                              const SizedBox(height: 14),
                            ],
                            Text(
                              inr(l['price'] as num?),
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${l['title']}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w500,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _chip(
                                  context,
                                  Icons.auto_awesome_outlined,
                                  '${l['condition_label']}',
                                ),
                                if (l['storage'] != null)
                                  _chip(
                                    context,
                                    Icons.sd_storage_outlined,
                                    '${l['storage']}',
                                  ),
                                _chip(
                                  context,
                                  Icons.place_outlined,
                                  '${l['city']}${(marketplaceDistanceText(l['distance_km']) ?? '').replaceFirst(' · ', ' · ')}',
                                ),
                              ],
                            ),
                            if (l['place_label'] != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                '${l['place_label']}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.colors.textSecondary,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Text(
                              'Posted ${timeAgo(l['published_at'] as String?).toLowerCase()}',
                              style: TextStyle(
                                fontSize: 12,
                                color: context.colors.textSecondary,
                              ),
                            ),
                            if (l['is_mine'] == true) ...[
                              const SizedBox(height: 16),
                              ListingStatsCard(listing: l),
                            ],
                            const SizedBox(height: 22),
                            ListingSpecsCard(listing: l),
                            if ((l['description'] as String).isNotEmpty) ...[
                              const SizedBox(height: 22),
                              const Text(
                                'Description',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                l['description'] as String,
                                style: TextStyle(
                                  fontSize: 14,
                                  height: 1.5,
                                  color: context.colors.textSecondary,
                                ),
                              ),
                            ],
                            const SizedBox(height: 22),
                            ListingSellerCard(listing: l),
                            if (l['is_mine'] != true) ...[
                              const SizedBox(height: 14),
                              const ListingSafetyBox(),
                              const SizedBox(height: 6),
                              Center(
                                child: TextButton.icon(
                                  onPressed: () => _report(context),
                                  icon: const Icon(
                                    Icons.flag_outlined,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Report this ad',
                                    style: TextStyle(fontSize: 13),
                                  ),
                                  style: TextButton.styleFrom(
                                    foregroundColor:
                                        context.colors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
          bottomNavigationBar: l == null
              ? null
              : l['is_mine'] == true
              ? ListingOwnerBar(
                  state: '${l['state']}',
                  busy: vm.busy,
                  onRemove: () => _confirmRemove(context),
                  onEdit: () async {
                    if (await openPostListing(context, listing: l)) {
                      vm.load();
                    }
                  },
                  onToggleSold: () => _setState(
                    context,
                    l['state'] == 'sold' ? 'active' : 'sold',
                  ),
                )
              : l['state'] != 'active'
              ? const SizedBox.shrink()
              : ListingBuyerBar(
                  allowWhatsApp:
                      l['contact'] == null || l['contact']['whatsapp'] == true,
                  onCall: () => _call(context),
                  onWhatsApp: () => _whatsapp(context, l),
                  onChat: () => _chat(context, l),
                ),
        );
      },
    );
  }
}
