import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_empty_state.dart';
import '../../common/widgets/common.dart';
import '../../common/widgets/marketplace_widgets.dart';
import '../../common/widgets/shimmer.dart';
import '../../core/design.dart';
import '../../state/auth_state.dart';
import '../../state/market_state.dart';
import '../listing_details/listing_details_screen.dart';
import '../login/login_screen.dart';
import '../market/market_view_model.dart';

/// The shortlist of ads the user tapped the heart on.
///
/// This was a tab of the Market bar. It is a per-user list, so it sits with
/// the other per-user lists under Account.
class SavedListingsScreen extends StatelessWidget {
  const SavedListingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => SavedListingsViewModel(
        authState: c.read<AuthState>(),
        marketState: c.read<MarketState>(),
      )..load(),
      child: const _SavedListingsView(),
    );
  }
}

class _SavedListingsView extends StatelessWidget {
  const _SavedListingsView();

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    return Consumer<SavedListingsViewModel>(
      // Its own Scaffold: this was a tab inside [MarketScreen]'s and had none
      // of its own, so as a pushed route it drew with no Material ancestor --
      // black, with the debug underline on every line of text.
      builder: (context, vm, _) => Scaffold(
        backgroundColor: d.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeader(
              'Saved',
              back: true,
              subtitle: 'Phones you tapped the heart on',
            ),
            Expanded(
              child: !vm.loggedIn
                  ? AnimatedEmptyState(
                      kind: EmptyStateKind.favourites,
                      title: 'Log in to keep a shortlist',
                      message:
                          'Saved phones stay on your account, so you can compare them later.',
                      actionLabel: 'Log in',
                      onAction: () async {
                        if (await ensureLoggedIn(context)) vm.load();
                      },
                    )
                  : vm.loading && vm.items.isEmpty
                  ? const ShimmerMarketGrid()
                  : vm.error != null && vm.items.isEmpty
                  ? ErrorView(vm.error!, onRetry: vm.load)
                  : vm.items.isEmpty
                  ? AnimatedEmptyState(
                      kind: EmptyStateKind.favourites,
                      title: 'Nothing saved yet',
                      message:
                          'Tap the heart on any phone to keep it here while you decide.',
                      actionLabel: 'Browse phones',
                      onAction: () => Navigator.maybePop(context),
                    )
                  : RefreshIndicator(
                      onRefresh: vm.load,
                      child: GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: IconSpace.grid,
                              crossAxisSpacing: IconSpace.grid,
                              mainAxisExtent: ListingCard.gridExtent,
                            ),
                        itemCount: vm.items.length,
                        itemBuilder: (_, i) {
                          final item = Map<String, dynamic>.from(
                            vm.items[i] as Map,
                          );
                          return ListingCard(
                            listing: item,
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ListingScreen(
                                    listingId: item['id'] as int,
                                  ),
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
        ),
      ),
    );
  }
}
