import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_empty_state.dart';
import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../core/colors/app_colors.dart';
import '../../state/auth_state.dart';
import '../listing_details/listing_details_screen.dart';
import '../login/login_screen.dart';
import '../post_listing/post_listing_screen.dart';
import 'my_listings_view_model.dart';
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
    return Consumer<MyListingsViewModel>(
      builder: (context, vm, _) {
        final body = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              'My ads',
              back: !embedded,
              subtitle: embedded ? 'The phones you are selling' : null,
            ),
            Expanded(
              child: !vm.loggedIn
                  ? AnimatedEmptyState(
                      kind: EmptyStateKind.listings,
                      title: 'Log in to post an ad',
                      message:
                          'Sell your phone to people near you — posting is free.',
                      actionLabel: 'Log in',
                      onAction: () async {
                        if (await ensureLoggedIn(context)) vm.load();
                      },
                    )
                  : vm.loading && vm.items.isEmpty
                  ? const ShimmerList(count: 6)
                  : vm.error != null && vm.items.isEmpty
                  ? ErrorView(vm.error!, onRetry: vm.load)
                  : vm.items.isEmpty
                  ? AnimatedEmptyState(
                      kind: EmptyStateKind.listings,
                      message:
                          'Sell your phone to people near you — posting is free.',
                      actionLabel: 'Post a listing',
                      onAction: () async {
                        if (await openPostListing(context)) {
                          vm.load();
                        }
                      },
                    )
                  : RefreshIndicator(
                      onRefresh: vm.load,
                      child: ListView.separated(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          8,
                          16,
                          embedded ? 24 : 100,
                        ),
                        itemCount: vm.items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final l = Map<String, dynamic>.from(
                            vm.items[i] as Map,
                          );
                          return MyListingRow(
                            listing: l,
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ListingScreen(listingId: l['id'] as int),
                                ),
                              );
                              vm.load();
                            },
                          );
                        },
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
            foregroundColor: AppColors.headerGreen,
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
