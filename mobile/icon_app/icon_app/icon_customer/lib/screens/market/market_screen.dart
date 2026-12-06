import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/colors/app_colors.dart';
import '../../state/market_state.dart';
import '../chat_list/chat_list_screen.dart';
import '../my_listings/my_listings_screen.dart';
import '../post_listing/post_listing_screen.dart';
import 'market_view_model.dart';
import 'widgets/browse_tab.dart';

/// Market: the person-to-person listings feed.
///
/// This used to be a five-slot bottom bar of its own -- browse, chats, a lime
/// (+), my ads, saved -- which replaced the shell's bar whenever the service
/// was open. Chats and posting an ad are header actions now; my ads and saved
/// are per-user lists and live under Account with the others.
class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (c) => MarketTabViewModel(c.read<MarketState>())..init(),
        ),
        ChangeNotifierProvider(
          create: (c) =>
              BrowseListingsViewModel(marketState: c.read<MarketState>())
                ..load(reset: true),
        ),
      ],
      child: const _MarketView(),
    );
  }
}

class _MarketView extends StatelessWidget {
  const _MarketView();

  void _openChats(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const ChatListScreen()),
  );

  Future<void> _postAd(BuildContext context) async {
    if (!await openPostListing(context) || !context.mounted) return;
    context.read<BrowseListingsViewModel>().load(reset: true);
    // The ad they just wrote is the thing they want to see, and it is not in
    // the browse feed they are standing on.
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MyListingsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: BrowseTab(
      onOpenChats: () => _openChats(context),
      onPostAd: () => _postAd(context),
    ),
  );
}
