import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_empty_state.dart';
import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../core/colors/app_colors.dart';
import '../../state/auth_state.dart';
import '../chat_list/chat_list_screen.dart';
import '../listing_details/listing_details_screen.dart';
import '../login/login_screen.dart';
import '../post_listing/post_listing_screen.dart';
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
        final body = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              'Marketplace profile',
              back: !embedded,
              subtitle: embedded ? 'Overview, performance & your ads' : null,
            ),
            Expanded(
              child: !vm.loggedIn
                  ? AnimatedEmptyState(
                      kind: EmptyStateKind.listings,
                      title: 'Log in to post an ad',
                      message:
                          'Sell your phone to people near you. Posting is free.',
                      actionLabel: 'Log in',
                      onAction: () async {
                        if (await ensureLoggedIn(context)) vm.load();
                      },
                    )
                  : vm.loading && vm.items.isEmpty && vm.summary == null
                  ? const ShimmerList(count: 6)
                  : vm.error != null && vm.items.isEmpty && vm.summary == null
                  ? ErrorView(vm.error!, onRetry: vm.load)
                  : RefreshIndicator(
                      onRefresh: vm.load,
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          8,
                          16,
                          embedded ? 24 : 100,
                        ),
                        children: [
                          MarketProfileDashboard(
                            user: user,
                            summary: vm.summary,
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
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Your listings',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (vm.items.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: const Text(
                                'No listings yet. Tap "Create listing" above to post your phone for free.',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13.5,
                                ),
                              ),
                            )
                          else
                            for (var i = 0; i < vm.items.length; i++) ...[
                              if (i > 0) const SizedBox(height: 10),
                              MyListingRow(
                                listing: Map<String, dynamic>.from(
                                  vm.items[i] as Map,
                                ),
                                onTap: () async {
                                  final id = (vm.items[i] as Map)['id'] as int;
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          ListingScreen(listingId: id),
                                    ),
                                  );
                                  vm.load();
                                },
                              ),
                            ],
                        ],
                      ),
                    ),
            ),
          ],
        );

        if (embedded) return body;
        return Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'sell-fab-mine',
            onPressed: () async {
              if (await openPostListing(context)) vm.load();
            },
            backgroundColor: AppColors.accent,
            foregroundColor: AppColors.primary,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            icon: const Icon(Icons.add),
            label: const Text(
              'Post an ad',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          body: body,
        );
      },
    );
  }
}
