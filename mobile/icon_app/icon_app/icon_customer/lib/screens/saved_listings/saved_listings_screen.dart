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
import '../../theme/app_spacing.dart';

/// The shortlist of ads the user tapped the heart on.
///
/// Reached from Account in the one-bar layout, and as a tab of the market's
/// own bar in the classic one. [embedded] is the difference: embedded it is a
/// tab body inside another Scaffold and needs no chrome of its own; pushed it
/// is a route and must bring both a Scaffold and a back button.
class SavedListingsScreen extends StatelessWidget {
  final bool embedded;
  final VoidCallback? onBrowse;

  const SavedListingsScreen({super.key, this.embedded = false, this.onBrowse});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => SavedListingsViewModel(
        authState: c.read<AuthState>(),
        marketState: c.read<MarketState>(),
      )..load(),
      child: _SavedListingsView(embedded: embedded, onBrowse: onBrowse),
    );
  }
}

class _SavedListingsView extends StatelessWidget {
  final bool embedded;
  final VoidCallback? onBrowse;

  const _SavedListingsView({required this.embedded, required this.onBrowse});

  @override
  Widget build(BuildContext context) {
    final d = IconDesign.of(context);
    return Consumer<SavedListingsViewModel>(
      builder: (context, vm, _) {
        final body = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              'Saved',
              back: !embedded,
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
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          8,
                          AppSpacing.page,
                          24,
                        ),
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
        );
        // Embedded it sits inside the market Scaffold. Pushed it is a route,
        // and without a Scaffold of its own it would draw with no Material
        // ancestor -- black, with the debug underline on every line.
        return embedded
            ? body
            : Scaffold(backgroundColor: d.background, body: body);
      },
    );
  }
}
