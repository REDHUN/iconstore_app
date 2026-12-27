import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../state/auth_state.dart';
import '../../theme/theme.dart';
import '../chat_list/chat_list_screen.dart';
import '../listing_details/listing_details_screen.dart';
import '../login/login_screen.dart';
import '../market/widgets/market_filter_bar.dart' show MarketChip;
import '../post_listing/post_listing_screen.dart';
import '../saved_listings/saved_listings_screen.dart';
import '../sell_start/sell_start_screen.dart';
import '../shell/widgets/light_empty.dart';
import '../shell/widgets/sky_sheet_page.dart';
import 'my_listings_view_model.dart';
import 'widgets/my_listing_row.dart';
import 'widgets/seller_cards.dart';
import 'widgets/seller_top.dart';

/// The Seller hub: a new ad, the chats about the ones there are, and the ads.
///
/// [embedded] when shown as a tab in [MarketScreen]: the tabs above it bring the
/// sky, so it has neither a sky nor a Back button of its own.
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

  static const _name = 'Seller hub';

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user;
    final vm = context.watch<MyListingsViewModel>();
    final waiting = _number(vm.summary, 'chats_to_answer');
    final active = vm.summary != null
        ? _number(vm.summary, 'active_listings')
        : vm.loading || vm.error != null
        ? null
        : vm.countFor('active');

    void openChats() => _open(context, const ChatListScreen(), then: vm.load);

    if (embedded) {
      return LayoutBuilder(
        builder: (context, box) => DecoratedBox(
          decoration: BoxDecoration(
            gradient: AppSeller.ground(context.colors, box.maxHeight),
          ),
          child: _body(context, vm, [
            _PageTitle(
              title: _name,
              chats: SellerChatsButton(
                waiting: waiting,
                onTap: openChats,
                onPage: true,
              ),
            ),
            if (vm.loggedIn) SellerProfile(user: user, active: active),
          ]),
        ),
      );
    }

    // The top stays while the page scrolls. On a low screen that would leave
    // little of the page, so there the name goes with it.
    final low = MediaQuery.sizeOf(context).height < AppRepair.lowScreen;
    return SkySheetPage(
      title: (_, ink) => SkyTitle(_name, ink: ink),
      beside: (_, _) => SellerChatsButton(waiting: waiting, onTap: openChats),
      besideEnd: AppSeller.chatsSide,
      below: !vm.loggedIn || low
          ? null
          : (_, ink) => Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSeller.profileTop,
                AppSpacing.page,
                AppSeller.profileFoot,
              ),
              child: SellerProfile(user: user, active: active, ink: ink),
            ),
      child: _body(context, vm, [
        if (vm.loggedIn && low) SellerProfile(user: user, active: active),
      ]),
    );
  }

  static int _number(Map<String, dynamic>? summary, String key) =>
      (summary?[key] as num?)?.toInt() ?? 0;

  /// The page under its top. [head] is what stands above the first card and
  /// scrolls with the page.
  Widget _body(
    BuildContext context,
    MyListingsViewModel vm,
    List<Widget> head,
  ) {
    if (!vm.loggedIn) {
      return _under(
        context,
        head,
        LightEmpty(
          picture: AppSeller.tag,
          title: 'Log in to post an ad',
          line: 'Sell your phone to people near you. Posting is free.',
          action: 'Log in',
          onAction: () async {
            if (await ensureLoggedIn(context)) vm.load();
          },
        ),
      );
    }
    final nothing = vm.items.isEmpty && vm.summary == null;
    if (nothing && vm.loading) {
      return _under(context, head, const ShimmerList(count: 6));
    }
    if (nothing && vm.error != null) {
      return _under(context, head, ErrorView(vm.error!, onRetry: vm.load));
    }
    return _Content(vm: vm, head: head, embedded: embedded);
  }

  /// [child] with [head] over it, for a page that is not a list.
  Widget _under(BuildContext context, List<Widget> head, Widget child) =>
      head.isEmpty
      ? child
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: SkySheetPage.sides(
                context,
              ).copyWith(top: AppSeller.pageTop),
              child: head.first,
            ),
            Expanded(child: child),
          ],
        );
}

void _open(BuildContext context, Widget page, {VoidCallback? then}) async {
  await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  then?.call();
}

/// "Seller hub" on the page itself, under the tabs of the Marketplace.
class _PageTitle extends StatelessWidget {
  final String title;
  final Widget chats;

  const _PageTitle({required this.title, required this.chats});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(title, style: AppRepair.heading(context.text)),
        ),
      ),
      chats,
    ],
  );
}

class _Content extends StatelessWidget {
  final MyListingsViewModel vm;
  final List<Widget> head;
  final bool embedded;

  const _Content({
    required this.vm,
    required this.head,
    required this.embedded,
  });

  static const _filters = [
    ('all', 'All'),
    ('active', 'Active'),
    ('sold', 'Sold'),
    ('renew', 'Needs renewal'),
  ];

  @override
  Widget build(BuildContext context) {
    final sides = SkySheetPage.sides(context);
    final summary = vm.summary;
    final ads = vm.filteredItems;

    int number(String key) => (summary?[key] as num?)?.toInt() ?? 0;
    Widget row(Widget child, {double top = 0}) => Padding(
      padding: sides.copyWith(top: top),
      child: child,
    );

    return RefreshIndicator(
      onRefresh: vm.load,
      child: ListView(
        padding: EdgeInsets.only(
          top: AppSeller.pageTop,
          bottom:
              AppSeller.pageFoot +
              (embedded ? 0 : MediaQuery.paddingOf(context).bottom),
        ),
        children: [
          for (final (i, part) in head.indexed)
            row(part, top: i == 0 ? 0 : AppSeller.profileTop),
          row(
            SellPhoneCard(
              onStart: () async {
                if (await openPostListing(context)) vm.load();
              },
            ),
            top: head.isEmpty ? 0 : AppSeller.pageTop,
          ),
          row(
            SellToIconCard(
              onTap: () => _open(context, const SellStartScreen()),
            ),
            top: AppSeller.gap,
          ),
          row(
            SellerShortcuts(
              waiting: number('chats_to_answer'),
              onChats: () =>
                  _open(context, const ChatListScreen(), then: vm.load),
              onSaved: () => _open(context, const SavedListingsScreen()),
            ),
            top: AppSeller.gap,
          ),
          row(
            Semantics(
              header: true,
              child: Text('Listings', style: AppSeller.section(context.text)),
            ),
            top: AppSeller.listTop,
          ),
          if (vm.items.isEmpty)
            row(const SellerNoAds(), top: AppSeller.listGap)
          else ...[
            // Without an answer from the server there is nothing to say.
            if (summary != null)
              row(
                SellerStats(
                  views: number('clicks_on_listings'),
                  leads: number('contact_taps'),
                  saved: number('saved_count'),
                ),
                top: AppSeller.listGap,
              ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              padding: sides.copyWith(
                top: AppSeller.chipsTop,
                bottom: AppSeller.chipsFoot,
              ),
              child: Row(
                children: [
                  for (final (key, label) in _filters) ...[
                    if (key != _filters.first.$1)
                      const SizedBox(width: AppSeller.chipGap),
                    MarketChip(
                      label: '$label (${vm.countFor(key)})',
                      chosen: vm.filter == key,
                      oneOf: true,
                      onTap: () => vm.setFilter(key),
                    ),
                  ],
                ],
              ),
            ),
            if (ads.isEmpty)
              row(
                SellerNote(
                  vm.filter == 'renew'
                      ? 'No listings need renewal right now.'
                      : 'No listings in this category.',
                ),
              ),
            for (final (i, raw) in ads.indexed)
              row(
                _ad(context, Map<String, dynamic>.from(raw as Map)),
                top: i == 0 ? 0 : AppSeller.adGap,
              ),
          ],
        ],
      ),
    );
  }

  Widget _ad(BuildContext context, Map<String, dynamic> ad) {
    final id = ad['id'] as int;

    // The ad can be gone from the list by the time the server has answered, so
    // the page itself says how it went.
    Future<void> tell(Future<Object?> asked, String done) async {
      final err = await asked;
      if (!context.mounted) return;
      showMessage(context, err ?? done, success: err == null);
    }

    return MyListingRow(
      key: ValueKey(id),
      listing: ad,
      onTap: () => _open(context, ListingScreen(listingId: id), then: vm.load),
      onRenew: () =>
          tell(vm.renewListing(id), 'Listing renewed and bumped to top.'),
      onMarkSold: () => tell(vm.setListingState(id, 'sold'), 'Marked as sold.'),
      onRelist: () =>
          tell(vm.setListingState(id, 'active'), 'Listing is active again.'),
    );
  }
}
