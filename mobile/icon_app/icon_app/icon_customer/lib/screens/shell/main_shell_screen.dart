import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/design/icon_navigation.dart';
import '../../core/colors/app_colors.dart';
import '../account/account_screen.dart';
import '../market/market_screen.dart';
import '../repair_landing/repair_landing_screen.dart';
import '../search/search_screen.dart';
import '../shop/shop_screen.dart';
import 'main_shell_view_model.dart';
import 'widgets/fade_indexed_stack.dart';
import 'widgets/service_bar.dart';

/// Top-level customer shell coordinating Store, Marketplace, Repair, Search, and Profile.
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

  /// Navigate to a service: 0 = iCON Store, 1 = Marketplace, 2 = Repair.
  static void goToSection(BuildContext context, int index) =>
      _maybeVm(context)?.setSection(index);

  /// Backward-compatible alias mapping old 5-tab indices onto the 3 services.
  static void goToTab(BuildContext context, int index) {
    const map = [0, 0, 1, 2, -1];
    final target = index >= 0 && index < map.length ? map[index] : 0;
    final vm = _maybeVm(context);
    if (target == -1) {
      if (vm != null) {
        vm.setTab(ShellTab.profile.index);
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AccountScreen()),
        );
      }
      return;
    }
    vm?.goToLegacyTab(index);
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
      builder: (context, state, _) {
        final storeMode = state.storeMode;
        final browse = Column(
          children: [
            if (!storeMode)
              ServiceBar(index: state.section, onSelect: vm.setSection),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: !storeMode,
                child: FadeIndexedStack(
                  index: state.section,
                  children: [
                    ShopScreen(
                      activeSection: state.section,
                      onSelectSection: vm.setSection,
                      showProfileAction: false,
                    ),
                    const MarketScreen(),
                    const RepairStartScreen(),
                  ],
                ),
              ),
            ),
          ],
        );

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: AppColors.background,
            body: FadeIndexedStack(
              index: state.tabIndex,
              children: [
                browse,
                const SearchScreen(
                  key: ValueKey('shell-search'),
                  showBack: false,
                ),
                const AccountScreen(),
              ],
            ),
            bottomNavigationBar: state.showShellNav
                ? IconBottomNavigation(
                    currentIndex: state.tabIndex,
                    onSelect: vm.setTab,
                    items: const [
                      IconNavItem(
                        label: 'Home',
                        icon: Icons.home_outlined,
                        activeIcon: Icons.home_rounded,
                      ),
                      IconNavItem(
                        label: 'Search',
                        icon: Icons.search_outlined,
                        activeIcon: Icons.search_rounded,
                      ),
                      IconNavItem(
                        label: 'Profile',
                        icon: Icons.person_outline_rounded,
                        activeIcon: Icons.person_rounded,
                      ),
                    ],
                  )
                : null,
          ),
        );
      },
    );
  }
}
