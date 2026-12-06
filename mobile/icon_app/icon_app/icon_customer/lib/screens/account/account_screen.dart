import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../core/colors/app_colors.dart';
import '../../state/auth_state.dart';
import '../login/login_screen.dart';
import '../my_listings/my_listings_screen.dart';
import '../notifications/notifications_screen.dart';
import '../orders/orders_screen.dart';
import '../profile/profile_screen.dart';
import '../repairs/repairs_screen.dart';
import '../stores/stores_screen.dart';
import 'account_view_model.dart';
import 'widgets/account_profile_card.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AccountViewModel(),
      child: const _AccountView(),
    );
  }
}

class _AccountView extends StatelessWidget {
  const _AccountView();

  Future<void> _editServer(BuildContext context) async {
    final vm = context.read<AccountViewModel>();
    final ctrl = TextEditingController(text: vm.serverBaseUrl);
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Server address'),
        content: TextField(
          controller: ctrl,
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

    VoidCallback open(Widget Function() page, {bool needsLogin = true}) =>
        () async {
          if (needsLogin && !await ensureLoggedIn(context)) return;
          if (context.mounted) {
            Navigator.push(context, MaterialPageRoute(builder: (_) => page()));
          }
        };

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader('Account'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                AccountProfileCard(
                  user: user,
                  onEditProfile: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ProfileScreen()),
                  ),
                  onLogin: () => ensureLoggedIn(context),
                ),
                const SizedBox(height: 20),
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
                      Icons.build_outlined,
                      'Repairs',
                      onTap: open(() => const RepairsScreen()),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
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
                      Icons.dns_outlined,
                      'Server',
                      subtitle: serverBaseUrl,
                      onTap: () => _editServer(context),
                    ),
                    if (user != null)
                      GroupTile(
                        Icons.logout,
                        'Log out',
                        color: AppColors.error,
                        chevron: false,
                        onTap: () => context.read<AuthState>().logout(),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'iCON · Sell · Buy refurbished · Repair',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
