import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../core/colors/app_colors.dart';
import '../../state/market_state.dart';
import '../chat_list/chat_list_screen.dart';
import '../my_listings/my_listings_screen.dart';
import '../post_listing/post_listing_screen.dart';
import 'market_view_model.dart';
import 'widgets/browse_tab.dart';
import 'widgets/market_bottom_bar.dart';
import 'widgets/saved_tab.dart';

/// Marketplace shell: browse / chats / my ads / saved, with central Sell CTA.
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

  void _selectTab(BuildContext context, int index) {
    final tabVm = context.read<MarketTabViewModel>();
    if (!tabVm.selectTab(index)) return;
    AppHaptics.tap();
    if (index == 0) {
      context.read<BrowseListingsViewModel>().load(reset: true);
    }
  }

  Future<void> _sell(BuildContext context) async {
    if (await openPostListing(context) && context.mounted) {
      context.read<BrowseListingsViewModel>().load(reset: true);
      context.read<MarketTabViewModel>().forceTab(2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tab = context.select<MarketTabViewModel, int>((m) => m.tab);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: tab,
        children: [
          BrowseTab(onOpenChats: () => _selectTab(context, 1)),
          const ChatListScreen(),
          const MyListingsScreen(embedded: true),
          SavedTab(onBrowse: () => _selectTab(context, 0)),
        ],
      ),
      bottomNavigationBar: MarketBottomBar(
        index: tab,
        onSelect: (i) => _selectTab(context, i),
        onSell: () => _sell(context),
      ),
    );
  }
}
