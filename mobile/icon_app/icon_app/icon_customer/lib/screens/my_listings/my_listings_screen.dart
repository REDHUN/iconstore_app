import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_empty_state.dart';
import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../state/auth_state.dart';
import '../../theme/theme.dart';
import '../chat_list/chat_list_screen.dart';
import '../listing_details/listing_details_screen.dart';
import '../login/login_screen.dart';
import '../post_listing/post_listing_screen.dart';
import '../saved_listings/saved_listings_screen.dart';
import '../sell_start/sell_start_screen.dart';
import 'my_listings_view_model.dart';
import 'widgets/market_profile_dashboard.dart';
import 'widgets/my_listing_row.dart';

/// [embedded] when shown as a tab in [MarketScreen]: hides back arrow & FAB.
class MyListingsScreen extends StatelessWidget {
  final bool embedded;

  const MyListingsScreen({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) =>
          MyListingsViewModel(authState: c.read<AuthState>())..load(),
      child: _MyListingsView(embedded: embedded),
    );
  }
}

class _MyListingsView extends StatelessWidget {
  final bool embedded;

  const _MyListingsView({required this.embedded});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user;
    return Consumer<MyListingsViewModel>(
      builder: (context, vm, _) {
        final body = !vm.loggedIn
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader('Seller hub', back: !embedded),
                  Expanded(
                    child: AnimatedEmptyState(
                      kind: EmptyStateKind.listings,
                      title: 'Log in to post an ad',
                      message:
                          'Sell your phone to people near you. Posting is free.',
                      actionLabel: 'Log in',
                      onAction: () async {
                        if (await ensureLoggedIn(context)) vm.load();
                      },
                    ),
                  ),
                ],
              )
            : vm.loading && vm.items.isEmpty && vm.summary == null
            ? const SafeArea(child: ShimmerList(count: 6))
            : vm.error != null && vm.items.isEmpty && vm.summary == null
            ? SafeArea(child: ErrorView(vm.error!, onRetry: vm.load))
            : RefreshIndicator(
                onRefresh: vm.load,
                child: ListView(
                  padding: EdgeInsets.only(bottom: embedded ? 24 : 36),
                  children: [
                    MarketProfileDashboard(
                      user: user,
                      summary: vm.summary,
                      showBack: !embedded,
                      onCreateListing: () async {
                        if (await openPostListing(context)) vm.load();
                      },
                      onOpenChats: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ChatListScreen(),
                          ),
                        );
                        vm.load();
                      },
                      onSellToIcon: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SellStartScreen(),
                          ),
                        );
                      },
                      onTapActiveListings: () => vm.setFilter('active'),
                      onTapRenew: () => vm.setFilter('renew'),
                    ),
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.page,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _SellerHubTabs(
                            listingsCount: vm.items.length,
                            chatsCount:
                                (vm.summary?['chats_to_answer'] as num?)
                                    ?.toInt() ??
                                0,
                            savedCount:
                                (vm.summary?['saved_count'] as num?)?.toInt() ??
                                0,
                            onOpenChats: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ChatListScreen(),
                                ),
                              );
                              vm.load();
                            },
                            onOpenSaved: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const SavedListingsScreen(),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          if (vm.items.isNotEmpty) ...[
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (final entry in const [
                                    ('all', 'All'),
                                    ('active', 'Active'),
                                    ('sold', 'Sold'),
                                    ('renew', 'Needs renewal'),
                                  ]) ...[
                                    if (entry.$1 != 'all')
                                      const SizedBox(width: 8),
                                    ChoiceChip(
                                      label: Text(
                                        '${entry.$2} (${vm.countFor(entry.$1)})',
                                      ),
                                      selected: vm.filter == entry.$1,
                                      onSelected: (_) => vm.setFilter(entry.$1),
                                      selectedColor:
                                          context.colors.actionPrimary,
                                      backgroundColor: context.colors.surface,
                                      labelStyle: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: vm.filter == entry.$1
                                            ? context.colors.onActionPrimary
                                            : context.colors.textPrimary,
                                      ),
                                      side: BorderSide(
                                        color: vm.filter == entry.$1
                                            ? context.colors.mainInk
                                            : context.colors.borderHairline,
                                      ),
                                      showCheckmark: false,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (vm.items.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: context.colors.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: context.colors.borderHairline,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      color: context.colors.surfaceMuted,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      Icons.smartphone_rounded,
                                      color: context.colors.textSecondary,
                                      size: 26,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Your ads will live here',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: context.colors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          'Post your first phone above. Views and chats show up on each ad.',
                                          style: TextStyle(
                                            color: context.colors.textSecondary,
                                            fontSize: 12.5,
                                            height: 1.35,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else if (vm.filteredItems.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: context.colors.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: context.colors.borderHairline,
                                ),
                              ),
                              child: Text(
                                vm.filter == 'renew'
                                    ? 'No listings need renewal right now.'
                                    : 'No listings in this category.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: context.colors.textSecondary,
                                  fontSize: 13.5,
                                ),
                              ),
                            )
                          else
                            for (
                              var i = 0;
                              i < vm.filteredItems.length;
                              i++
                            ) ...[
                              if (i > 0) const SizedBox(height: 10),
                              Builder(
                                builder: (context) {
                                  final item = Map<String, dynamic>.from(
                                    vm.filteredItems[i] as Map,
                                  );
                                  final id = item['id'] as int;
                                  return MyListingRow(
                                    listing: item,
                                    onTap: () async {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              ListingScreen(listingId: id),
                                        ),
                                      );
                                      vm.load();
                                    },
                                    onRenew: () async {
                                      final err = await vm.renewListing(id);
                                      if (!context.mounted) return;
                                      showMessage(
                                        context,
                                        err ??
                                            'Listing renewed and bumped to top.',
                                      );
                                    },
                                    onMarkSold: () async {
                                      final err = await vm.setListingState(
                                        id,
                                        'sold',
                                      );
                                      if (!context.mounted) return;
                                      showMessage(
                                        context,
                                        err ?? 'Marked as sold.',
                                      );
                                    },
                                    onRelist: () async {
                                      final err = await vm.setListingState(
                                        id,
                                        'active',
                                      );
                                      if (!context.mounted) return;
                                      showMessage(
                                        context,
                                        err ?? 'Listing is active again.',
                                      );
                                    },
                                  );
                                },
                              ),
                            ],
                        ],
                      ),
                    ),
                  ],
                ),
              );

        if (embedded) return body;
        return Scaffold(backgroundColor: context.colors.pageGround, body: body);
      },
    );
  }
}

class _SellerHubTabs extends StatelessWidget {
  final int listingsCount;
  final int chatsCount;
  final int savedCount;
  final VoidCallback onOpenChats;
  final VoidCallback onOpenSaved;

  const _SellerHubTabs({
    required this.listingsCount,
    required this.chatsCount,
    required this.savedCount,
    required this.onOpenChats,
    required this.onOpenSaved,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: context.colors.borderHairline),
        ),
      ),
      child: Row(
        children: [
          _tab(context, label: 'Listings', count: listingsCount, active: true),
          const SizedBox(width: 20),
          _tab(
            context,
            label: 'Chats',
            count: chatsCount,
            active: false,
            onTap: onOpenChats,
          ),
          const SizedBox(width: 20),
          _tab(
            context,
            label: 'Saved',
            count: savedCount,
            active: false,
            onTap: onOpenSaved,
          ),
        ],
      ),
    );
  }

  Widget _tab(
    BuildContext context, {
    required String label,
    required int count,
    required bool active,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
      child: Container(
        padding: const EdgeInsets.only(bottom: 10, top: 4),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: active ? context.colors.mainInk : AppPalette.transparent,
              width: 2.2,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active
                    ? context.colors.textPrimary
                    : context.colors.textSecondary,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: active
                    ? context.colors.actionPrimary
                    : context.colors.surfaceMuted,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: active
                      ? context.colors.onActionPrimary
                      : context.colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
