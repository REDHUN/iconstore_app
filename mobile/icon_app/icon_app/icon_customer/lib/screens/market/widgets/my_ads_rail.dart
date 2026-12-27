import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../common/widgets/design/icon_primitives.dart';
import '../../../common/widgets/marketplace_widgets.dart';
import '../../../core/design.dart';
import '../../../theme/theme.dart';
import '../../listing_details/listing_details_screen.dart';
import '../../my_listings/my_listings_screen.dart';
import '../../my_listings/my_listings_view_model.dart';

/// The viewer's own ads, in a section of their own above the browse feed.
///
/// Your ads are in the same public feed as everyone else's, so they used to be
/// scattered through the grid wherever the sort put them — the one place you
/// could not reliably find the thing you just posted. This pulls them out and
/// puts them first; [BrowseListingsViewModel.othersItems] takes them back out
/// of the grid so no ad is listed twice on one screen.
///
/// It takes up no room at all when there is nothing to show: logged out, still
/// loading, failed, or nothing posted yet. The feed below is the whole point
/// of the screen for those people, and an empty "Your ads" box above it would
/// only push the phones down.
class MyAdsRail extends StatelessWidget {
  /// Called after returning from a listing, so the feed can pick up a change.
  final VoidCallback? onChanged;

  const MyAdsRail({super.key, this.onChanged});

  /// A quiet line under the title: how many are live, and how many are asking
  /// to be renewed, which is the one thing here that needs acting on.
  String? _subtitle(List<Map<String, dynamic>> ads) {
    final live = ads.where((a) => a['state'] == 'active').length;
    final renew = ads.where((a) => a['needs_renewal'] == true).length;
    final parts = <String>[
      if (live > 0) '$live live',
      if (renew > 0) '$renew to renew',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  Future<void> _open(BuildContext context, int listingId) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ListingScreen(listingId: listingId)),
    );
    onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MyListingsViewModel>();
    if (!vm.loggedIn || vm.error != null) return const SizedBox.shrink();

    final ads = vm.items
        .whereType<Map>()
        .map((raw) => Map<String, dynamic>.from(raw))
        .toList();
    if (ads.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: IconSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IconSectionHeader(
            'Your ads',
            trailing: _subtitle(ads),
            actionLabel: 'Manage',
            onAction: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MyListingsScreen()),
              );
              onChanged?.call();
            },
          ),
          const SizedBox(height: IconSpace.md),
          SizedBox(
            height: ListingCard.extentFor(context, width: AppMarket.railCard),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              // The shadow of a card reaches past its foot.
              clipBehavior: Clip.none,
              padding: const EdgeInsets.symmetric(horizontal: IconSpace.screen),
              itemCount: ads.length,
              separatorBuilder: (_, _) => const SizedBox(width: IconSpace.grid),
              itemBuilder: (_, i) => SizedBox(
                width: AppMarket.railCard,
                child: ListingCard(
                  listing: ads[i],
                  onTap: () => _open(context, ads[i]['id'] as int),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
