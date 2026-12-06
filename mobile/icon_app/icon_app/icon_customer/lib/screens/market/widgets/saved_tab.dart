import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../common/widgets/animations/animated_empty_state.dart';
import '../../../common/widgets/common.dart';
import '../../../common/widgets/marketplace_widgets.dart';
import '../../../common/widgets/shimmer.dart';
import '../../../core/design.dart';
import '../../../state/auth_state.dart';
import '../../../state/market_state.dart';
import '../../listing_details/listing_details_screen.dart';
import '../../login/login_screen.dart';
import '../market_view_model.dart';

/// Saved shortlist tab inside [MarketScreen].
class SavedTab extends StatelessWidget {
  final VoidCallback onBrowse;

  const SavedTab({super.key, required this.onBrowse});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => SavedListingsViewModel(
        authState: c.read<AuthState>(),
        marketState: c.read<MarketState>(),
      )..load(),
      child: _SavedTabView(onBrowse: onBrowse),
    );
  }
}

class _SavedTabView extends StatelessWidget {
  final VoidCallback onBrowse;

  const _SavedTabView({required this.onBrowse});

  @override
  Widget build(BuildContext context) {
    return Consumer<SavedListingsViewModel>(
      builder: (context, vm, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader('Saved', subtitle: 'Phones you tapped the heart on'),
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
                    onAction: onBrowse,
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
                                builder: (_) =>
                                    ListingScreen(listingId: item['id'] as int),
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
    );
  }
}
