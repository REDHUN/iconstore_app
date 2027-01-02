import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/shop_pages.dart';
import '../../common/widgets/common.dart';
import '../../state/auth_state.dart';
import '../../theme/theme.dart';
import '../../ui/components/app_glyph.dart';
import '../login/login_screen.dart';
import '../login/widgets/login_link.dart';
import '../market/widgets/market_filter_bar.dart' show showMarketChoices;
import '../my_listings/my_listings_screen.dart';
import '../notifications/notifications_screen.dart';
import '../orders/orders_screen.dart';
import '../profile/profile_screen.dart';
import '../repairs/repairs_screen.dart';
import '../saved_listings/saved_listings_screen.dart';
import '../sell_requests/sell_requests_screen.dart';
import '../shell/main_shell_screen.dart';
import '../shell/main_shell_view_model.dart';
import '../shell/widgets/sky_page.dart';
import '../shell/widgets/sky_sheet_page.dart';
import '../stores/stores_screen.dart';
import 'account_view_model.dart';
import 'widgets/account_more.dart';
import 'widgets/account_profile_card.dart';
import 'widgets/account_tiles.dart';
import 'widgets/delete_account.dart';

class AccountScreen extends StatelessWidget {
  /// Whether this app was built to try it out: in debug mode, or with
  /// `--dart-define=SHOW_SERVER=true`. Only then can the address of the server be
  /// seen and changed; a customer never sees that row.
  static const builtForTesting =
      kDebugMode || bool.fromEnvironment('SHOW_SERVER');

  final bool showServer;

  const AccountScreen({super.key, this.showServer = builtForTesting});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AccountViewModel()..loadNavStyle(),
      child: _AccountView(showServer: showServer),
    );
  }
}

class _AccountView extends StatelessWidget {
  final bool showServer;

  const _AccountView({required this.showServer});

  Future<void> _pickNavStyle(BuildContext context) async {
    final vm = context.read<AccountViewModel>();
    const styles = [NavStyle.oneBar, NavStyle.classic];
    final choice = await showMarketChoices(
      context,
      heading: 'Navigation',
      choices: const ['One bar', 'Classic'],
      notes: const [
        'Store, Market, Repair, Sell and Account on one bar that is always '
            'there.',
        'Home, Search and Profile, with a Store/Marketplace/Repair switcher '
            'and the marketplace bar.',
      ],
      chosen: styles.indexOf(vm.navStyle),
    );
    if (choice == null || !context.mounted) return;
    final chosen = styles[choice];
    await vm.setNavStyle(chosen);
    if (!context.mounted) return;
    // Flip the shell live when there is one above us. Account is also a
    // pushed route, and there the choice simply applies on the next launch.
    MainShell.setStyle(context, chosen);
  }

  Future<void> _editServer(BuildContext context) async {
    final vm = context.read<AccountViewModel>();
    var url = vm.serverBaseUrl;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Server address'),
        content: TextFormField(
          initialValue: url,
          onChanged: (typed) => url = typed,
          // A URL on a prose keyboard with autocorrect on is miserable to
          // type and silently capitalises the scheme.
          keyboardType: TextInputType.url,
          autocorrect: false,
          textCapitalization: TextCapitalization.none,
          decoration: const InputDecoration(
            hintText: 'http://192.168.1.10:8099',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await vm.updateServerBaseUrl(url);
              if (c.mounted) Navigator.pop(c);
              if (context.mounted) {
                showMessage(
                  context,
                  'Server updated. Pull to refresh.',
                  success: true,
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Another page can only be under this one when it was opened from there, and
    // not when it is one of the bar at the foot.
    final back = SkyPage.canGoBack(context);
    return SkyPage(
      topHeight: (context, ink) =>
          _Title(ink: ink, back: back).heightOf(context),
      darkUnder: AppAccount.darkUnder,
      list: (context, ink, scroll) =>
          _list(context, _Title(ink: ink, back: back), scroll),
    );
  }

  Widget _list(BuildContext context, Widget title, ScrollController scroll) {
    final user = context.select<AuthState, Map<String, dynamic>?>(
      (a) => a.user,
    );
    final navStyle = context.select<AccountViewModel, NavStyle>(
      (m) => m.navStyle,
    );
    final inset = MediaQuery.paddingOf(context);
    final text = context.text;

    VoidCallback open(Widget Function() page, {bool needsLogin = true}) =>
        () async {
          if (needsLogin && !await ensureLoggedIn(context)) return;
          if (context.mounted) {
            Navigator.push(context, MaterialPageRoute(builder: (_) => page()));
          }
        };

    Widget heading(String words) => Padding(
      padding: const EdgeInsets.only(
        top: AppAccount.sectionTop,
        bottom: AppAccount.sectionGap,
      ),
      child: Semantics(
        header: true,
        child: Text(words, style: AppAccount.section(text)),
      ),
    );

    return ListView(
      controller: scroll,
      padding: SkySheetPage.sides(
        context,
      ).copyWith(top: inset.top, bottom: AppAccount.pageFoot + inset.bottom),
      children: [
        title,
        AccountProfileCard(
          user: user,
          onEditProfile: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ProfileScreen()),
          ),
          onLogin: () => ensureLoggedIn(context),
        ),
        heading('Your activity'),
        AccountTiles(
          large: [
            (
              name: 'My orders',
              picture: AppAccount.orders,
              onTap: open(() => const OrdersScreen()),
            ),
            (
              name: 'My marketplace ads',
              picture: AppAccount.ads,
              onTap: open(() => const MyListingsScreen()),
            ),
          ],
          small: [
            (
              name: 'Saved ads',
              picture: AppAccount.saved,
              onTap: open(() => const SavedListingsScreen()),
            ),
            (
              name: 'Sell requests',
              picture: AppAccount.sell,
              onTap: open(() => const SellRequestsScreen()),
            ),
            (
              name: 'Repairs',
              picture: AppAccount.repairs,
              onTap: open(() => const RepairsScreen()),
            ),
          ],
        ),
        heading('More'),
        AccountMore(
          rows: [
            (
              glyph: AppGlyph.bell,
              name: 'Notifications',
              value: null,
              onTap: open(() => const NotificationsScreen()),
            ),
            (
              glyph: AppGlyph.store,
              name: 'Find an iCON store',
              value: null,
              onTap: open(() => const StoresScreen(), needsLogin: false),
            ),
            (
              glyph: AppGlyph.grid,
              name: 'Navigation',
              value: navStyle == NavStyle.classic ? 'Classic' : 'One bar',
              onTap: () => _pickNavStyle(context),
            ),
            (
              glyph: AppGlyph.receipt,
              name: 'Terms of use',
              value: null,
              onTap: () => openShopPage(context, ShopPage.terms),
            ),
            (
              glyph: AppGlyph.shield,
              name: 'Privacy policy',
              value: null,
              onTap: () => openShopPage(context, ShopPage.privacy),
            ),
            //  if (showServer)
            (
              glyph: AppGlyph.hardDrive,
              name: 'Server',
              value: context.select<AccountViewModel, String>(
                (m) => m.serverBaseUrl,
              ),
              onTap: () => _editServer(context),
            ),
          ],
        ),
        if (user != null) ...[
          const SizedBox(height: AppAccount.outTop),
          AccountLogOut(onTap: () => context.read<AuthState>().logout()),
          const SizedBox(height: AppSpacing.s8),
          LoginLink(
            'Delete my account',
            style: AppLogin.quietButton(
              text,
            ).copyWith(color: context.colors.danger),
            onPressed: () => askDeleteAccount(context),
          ),
        ],
        const SizedBox(height: AppAccount.lastTop),
        Text(
          'iCON · Sell · Buy refurbished · Repair',
          textAlign: TextAlign.center,
          style: AppAccount.last(text),
        ),
      ],
    );
  }
}

/// "Account" on the sky, with Back when there is a page to go back to.
class _Title extends StatelessWidget {
  final SkyInk ink;
  final bool back;

  const _Title({required this.ink, required this.back});

  double get _top => back ? AppAccount.titleTopBack : AppAccount.titleTop;

  /// To the card under it.
  double heightOf(BuildContext context) {
    final line = AppMarket.line(
      AppAccount.title(context.text, ink.words),
      MediaQuery.textScalerOf(
        context,
      ).clamp(maxScaleFactor: AppMasthead.maxTextScale),
    );
    return _top +
        (back ? math.max(AppSize.minTap, line) : line).ceilToDouble() +
        (back ? AppAccount.cardTop - _top : AppAccount.cardTop);
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: heightOf(context),
    child: Padding(
      padding: EdgeInsets.only(
        top: _top,
        bottom: back ? AppAccount.cardTop - _top : AppAccount.cardTop,
      ),
      child: Row(
        children: [
          if (back)
            Transform.translate(
              offset: const Offset(-AppAccount.backOut, 0),
              child: const SkyBack(),
            ),
          Expanded(
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: AppMasthead.maxTextScale,
              child: Semantics(
                header: true,
                child: Text(
                  'Account',
                  maxLines: 1,
                  style: AppAccount.title(context.text, ink.words),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
