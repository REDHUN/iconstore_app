import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../core/design.dart';
import '../../state/auth_state.dart';
import '../../theme/theme.dart';
import '../login/login_screen.dart';
import '../my_listings/my_listings_screen.dart';
import '../notifications/notifications_screen.dart';
import '../orders/orders_screen.dart';
import '../profile/profile_screen.dart';
import '../repairs/repairs_screen.dart';
import '../saved_listings/saved_listings_screen.dart';
import '../shell/main_shell_screen.dart';
import '../shell/main_shell_view_model.dart';
import '../sell_requests/sell_requests_screen.dart';
import '../stores/stores_screen.dart';
import 'account_view_model.dart';
import 'widgets/account_profile_card.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AccountViewModel()..loadNavStyle(),
      child: const _AccountView(),
    );
  }
}

class _AccountView extends StatelessWidget {
  const _AccountView();

  Future<void> _pickNavStyle(BuildContext context) async {
    final vm = context.read<AccountViewModel>();
    final chosen = await showModalBottomSheet<NavStyle>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                IconSpace.screen,
                0,
                IconSpace.screen,
                IconSpace.sm,
              ),
              child: Text('Navigation', style: context.iconType.section),
            ),
            for (final (style, title, subtitle) in const [
              (
                NavStyle.oneBar,
                'One bar',
                'Store, Market, Repair, Sell and Account on one bar that is '
                    'always there.',
              ),
              (
                NavStyle.classic,
                'Classic',
                'Home, Search and Profile, with a Store/Marketplace/Repair '
                    'switcher and the marketplace bar.',
              ),
            ])
              ListTile(
                onTap: () => Navigator.pop(c, style),
                leading: Icon(
                  style == vm.navStyle
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: style == vm.navStyle
                      ? context.colors.mainInk
                      : context.colors.textSecondary,
                ),
                title: Text(title, style: context.iconType.body),
                subtitle: Text(subtitle, style: context.iconType.caption),
              ),
            const SizedBox(height: IconSpace.sm),
          ],
        ),
      ),
    );
    if (chosen == null || !context.mounted) return;
    await vm.setNavStyle(chosen);
    if (!context.mounted) return;
    // Flip the shell live when there is one above us. Account is also a
    // pushed route, and there the choice simply applies on the next launch.
    MainShell.setStyle(context, chosen);
  }

  Future<void> _editServer(BuildContext context) async {
    final vm = context.read<AccountViewModel>();
    final ctrl = TextEditingController(text: vm.serverBaseUrl);
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Server address'),
        content: TextField(
          controller: ctrl,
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
              await vm.updateServerBaseUrl(ctrl.text);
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
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthState, Map<String, dynamic>?>(
      (a) => a.user,
    );
    final serverBaseUrl = context.select<AccountViewModel, String>(
      (m) => m.serverBaseUrl,
    );
    final navStyle = context.select<AccountViewModel, NavStyle>(
      (m) => m.navStyle,
    );

    VoidCallback open(Widget Function() page, {bool needsLogin = true}) =>
        () async {
          if (needsLogin && !await ensureLoggedIn(context)) return;
          if (context.mounted) {
            Navigator.push(context, MaterialPageRoute(builder: (_) => page()));
          }
        };

    final d = IconDesign.of(context);

    return Scaffold(
      backgroundColor: d.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader('Account'),
          Expanded(
            child: ListView(
              padding: IconSpace.listPad,
              children: [
                AccountProfileCard(
                  user: user,
                  onEditProfile: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ProfileScreen()),
                  ),
                  onLogin: () => ensureLoggedIn(context),
                ),
                const SizedBox(height: IconSpace.xl),
                const GroupLabel('Your activity'),
                GroupCard(
                  children: [
                    GroupTile(
                      Icons.shopping_bag_outlined,
                      'My orders',
                      onTap: open(() => const OrdersScreen()),
                    ),
                    GroupTile(
                      Icons.sell_outlined,
                      'My marketplace ads',
                      onTap: open(() => const MyListingsScreen()),
                    ),
                    GroupTile(
                      Icons.favorite_border_rounded,
                      'Saved ads',
                      onTap: open(() => const SavedListingsScreen()),
                    ),
                    GroupTile(
                      Icons.currency_rupee_rounded,
                      'Sell requests',
                      onTap: open(() => const SellRequestsScreen()),
                    ),
                    GroupTile(
                      Icons.build_outlined,
                      'Repairs',
                      onTap: open(() => const RepairsScreen()),
                    ),
                  ],
                ),
                const SizedBox(height: IconSpace.xl),
                const GroupLabel('More'),
                GroupCard(
                  children: [
                    GroupTile(
                      Icons.notifications_none,
                      'Notifications',
                      onTap: open(() => const NotificationsScreen()),
                    ),
                    GroupTile(
                      Icons.storefront_outlined,
                      'Find an iCON store',
                      onTap: open(
                        () => const StoresScreen(),
                        needsLogin: false,
                      ),
                    ),
                    GroupTile(
                      Icons.dashboard_customize_outlined,
                      'Navigation',
                      subtitle: navStyle == NavStyle.classic
                          ? 'Classic'
                          : 'One bar',
                      onTap: () => _pickNavStyle(context),
                    ),
                    GroupTile(
                      Icons.dns_outlined,
                      'Server',
                      subtitle: serverBaseUrl,
                      onTap: () => _editServer(context),
                    ),
                    if (user != null)
                      GroupTile(
                        Icons.logout,
                        'Log out',
                        color: context.colors.danger,
                        chevron: false,
                        onTap: () => context.read<AuthState>().logout(),
                      ),
                  ],
                ),
                const SizedBox(height: IconSpace.xl),
                Text(
                  'iCON · Sell · Buy refurbished · Repair',
                  textAlign: TextAlign.center,
                  style: context.iconType.caption.copyWith(
                    fontSize: 12,
                    color: d.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
