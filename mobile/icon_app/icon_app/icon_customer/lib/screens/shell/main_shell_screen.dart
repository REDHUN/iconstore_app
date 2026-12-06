import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/design/icon_navigation.dart';
import '../../core/colors/app_colors.dart';
import '../account/account_screen.dart';
import '../market/market_screen.dart';
import '../repair_landing/repair_landing_screen.dart';
import '../sell_start/sell_start_screen.dart';
import '../shop/shop_screen.dart';
import 'main_shell_view_model.dart';
import 'widgets/fade_indexed_stack.dart';

/// Top-level customer shell.
///
/// One bottom bar, always present, never swapped. The three services used to
/// be a segmented control above a three-tab bar, and Marketplace replaced that
/// bar with five tabs of its own while Repair removed it altogether, so the
/// bottom of the screen meant three different things. They are top-level
/// destinations now, which is what they always were.
class MainShell extends StatelessWidget {
  final int initialService;

  const MainShell({super.key, this.initialService = 0});

  static MainShellViewModel? _maybeVm(BuildContext context) {
    try {
      return context.read<MainShellViewModel>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  /// Open one of the three services: 0 = iCON Store, 1 = Market, 2 = Repair.
  static void goToSection(BuildContext context, int index) =>
      _maybeVm(context)?.setSection(index);

  /// Open a shell destination, pushing Account if there is no shell above us.
  static void goToShellTab(BuildContext context, ShellTab tab) {
    final vm = _maybeVm(context);
    if (vm != null) {
      vm.setTab(tab.index);
      return;
    }
    if (tab == ShellTab.account) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AccountScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => MainShellViewModel(initialService: initialService),
      child: const _MainShellView(),
    );
  }
}

class _MainShellView extends StatelessWidget {
  const _MainShellView();

  @override
  Widget build(BuildContext context) {
    final vm = context.read<MainShellViewModel>();
    return Consumer<MainShellViewModel>(
      builder: (context, state, _) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: FadeIndexedStack(
            index: state.tabIndex,
            children: const [
              ShopScreen(showProfileAction: false),
              MarketScreen(),
              RepairStartScreen(),
              SellStartScreen(),
              AccountScreen(),
            ],
          ),
          bottomNavigationBar: IconBottomNavigation(
            currentIndex: state.tabIndex,
            onSelect: vm.setTab,
            items: const [
              IconNavItem(
                label: 'Store',
                icon: Icons.storefront_outlined,
                activeIcon: Icons.storefront_rounded,
              ),
              IconNavItem(
                label: 'Market',
                icon: Icons.sell_outlined,
                activeIcon: Icons.sell_rounded,
              ),
              IconNavItem(
                label: 'Repair',
                icon: Icons.build_outlined,
                activeIcon: Icons.build_rounded,
              ),
              IconNavItem(
                label: 'Sell',
                icon: Icons.currency_rupee_rounded,
                activeIcon: Icons.currency_rupee_rounded,
              ),
              IconNavItem(
                label: 'Account',
                icon: Icons.person_outline_rounded,
                activeIcon: Icons.person_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
