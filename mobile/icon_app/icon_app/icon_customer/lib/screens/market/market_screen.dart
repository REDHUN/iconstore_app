import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../core/colors/legacy_colors.dart';
import '../../state/auth_state.dart';
import '../../state/market_state.dart';
import '../chat_list/chat_list_screen.dart';
import '../my_listings/my_listings_screen.dart';
import '../my_listings/my_listings_view_model.dart';
import '../post_listing/post_listing_screen.dart';
import '../saved_listings/saved_listings_screen.dart';
import '../shell/widgets/service_bar.dart';
import 'market_view_model.dart';
import 'widgets/browse_tab.dart';
import 'widgets/market_bottom_bar.dart';
import 'widgets/market_top.dart';

/// Market: the person-to-person listings feed.
///
/// Two shapes, chosen by the navigation setting:
///
/// * [classicBar] false (default) -- just the feed. Chats and posting an ad
///   are header actions, and my ads, saved and sell requests are per-user
///   lists living under Account with the others. The shell's own bar is the
///   only bar on screen.
/// * [classicBar] true -- the original five-slot bar of its own: browse,
///   chats, a lime (+), my ads, saved. It replaces the shell's bar while
///   Market is open.
class MarketScreen extends StatelessWidget {
  final bool classicBar;

  /// Which of Store, Marketplace and Repair is open, and who is told when
  /// another is tapped. Without the second there are no such tabs over the page.
  final int activeSection;
  final ValueChanged<int>? onSelectSection;

  const MarketScreen({
    super.key,
    this.classicBar = false,
    this.activeSection = 1,
    this.onSelectSection,
  });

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
        // The viewer's own ads, shown in their own section at the top of the
        // feed. Provided here rather than inside the feed so that posting an
        // ad, or coming back from the seller hub, can refresh it.
        ChangeNotifierProvider(
          create: (c) =>
              MyListingsViewModel(authState: c.read<AuthState>())..load(),
        ),
      ],
      child: _MarketView(
        classicBar: classicBar,
        tabs: onSelectSection == null
            ? null
            : (open: activeSection, onSelect: onSelectSection!),
      ),
    );
  }
}

class _MarketView extends StatelessWidget {
  final bool classicBar;
  final MarketTabs? tabs;

  const _MarketView({required this.classicBar, required this.tabs});

  void _selectTab(BuildContext context, int index) {
    final tabVm = context.read<MarketTabViewModel>();
    if (!tabVm.selectTab(index)) return;
    AppHaptics.tap();
    if (index == 0) {
      context.read<BrowseListingsViewModel>().refresh();
    }
  }

  /// A page of the classic layout that has no tabs of its own, with the three
  /// tabs above it.
  Widget _withTabs(BuildContext context, Widget child) {
    final tabs = this.tabs;
    if (tabs == null) return child;
    return Column(
      children: [
        ServiceBar(index: tabs.open, onSelect: tabs.onSelect),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: child,
          ),
        ),
      ],
    );
  }

  Future<void> _postAd(BuildContext context) async {
    if (!await openPostListing(context) || !context.mounted) return;
    context.read<BrowseListingsViewModel>().load(reset: true);
    // The new ad belongs in "Your ads" at the top of the feed straight away.
    context.read<MyListingsViewModel>().load();
    if (classicBar) {
      // My ads is a tab here, so show it rather than pushing a second copy.
      context.read<MarketTabViewModel>().forceTab(2);
      return;
    }
    // The ad they just wrote is the thing they want to see, and it is not in
    // the browse feed they are standing on.
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MyListingsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!classicBar) {
      return Scaffold(
        backgroundColor: LegacyColors.background,
        body: BrowseTab(
          tabs: tabs,
          onOpenChats: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ChatListScreen()),
          ),
          onPostAd: () => _postAd(context),
        ),
      );
    }

    final tab = context.select<MarketTabViewModel, int>((m) => m.tab);
    return Scaffold(
      backgroundColor: LegacyColors.background,
      body: IndexedStack(
        index: tab,
        children: [
          BrowseTab(
            tabs: tabs,
            onOpenChats: () => _selectTab(context, 1),
            onPostAd: () => _postAd(context),
            showAccountAction: true,
          ),
          _withTabs(context, const ChatListScreen(embedded: true)),
          _withTabs(context, const MyListingsScreen(embedded: true)),
          _withTabs(
            context,
            SavedListingsScreen(
              embedded: true,
              onBrowse: () => _selectTab(context, 0),
            ),
          ),
        ],
      ),
      bottomNavigationBar: MarketBottomBar(
        index: tab,
        onSelect: (i) => _selectTab(context, i),
        onSell: () => _postAd(context),
      ),
    );
  }
}
