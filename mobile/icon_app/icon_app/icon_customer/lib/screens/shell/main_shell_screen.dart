import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/design/icon_navigation.dart';
import '../../core/colors/legacy_colors.dart';
import '../../core/di/service_locator.dart';
import '../../services/push_notification_service.dart';
import '../../state/market_state.dart';
import '../account/account_screen.dart';
import '../market/market_screen.dart';
import '../repair_landing/repair_landing_screen.dart';
import '../search/search_screen.dart';
import '../sell_start/sell_start_screen.dart';
import '../shop/shop_screen.dart';
import 'main_shell_view_model.dart';
import 'widgets/fade_indexed_stack.dart';
import 'widgets/service_bar.dart';

/// Top-level customer shell, in whichever navigation layout is set.
///
/// [NavStyle.oneBar] is the default: one bottom bar, always present, never
/// swapped, with the segmented service switcher above the three services so
/// both ways of changing service are available at the same time.
/// [NavStyle.classic] is the original three-layer arrangement, kept because the
/// user asked for both. Account offers the switch.
class MainShell extends StatelessWidget {
  final int initialService;
  final NavStyle style;

  const MainShell({
    super.key,
    this.initialService = 0,
    this.style = NavStyle.oneBar,
  });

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

  /// Switch layout on the shell above us, if there is one. When Account is
  /// a pushed route there is not, and the stored choice applies next launch.
  static void setStyle(BuildContext context, NavStyle style) =>
      _maybeVm(context)?.setStyle(style);

  /// Open a one-bar destination, pushing Account if there is no shell above
  /// us or if the classic layout has no home for it.
  static void goToShellTab(BuildContext context, ShellTab tab) {
    final vm = _maybeVm(context);
    if (vm != null && (vm.style == NavStyle.oneBar || tab.index <= 2)) {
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
      create: (c) => MainShellViewModel(
        initialService: initialService,
        initialStyle: style,
        marketState: c.read<MarketState>(),
        pushService: resolve<PushNotificationService>(),
      ),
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
        child: state.style == NavStyle.oneBar
            ? _OneBar(state: state, vm: vm)
            : _Classic(state: state, vm: vm),
      ),
    );
  }
}

/// Store · Market · Repair · Sell, on one bar that never changes, with the
/// service switcher back on top of the three services.
///
/// Both ways of switching service are live at once and share one piece of
/// state, so they can never disagree: the switcher and the first three slots of
/// the bottom bar both call [MainShellViewModel.setSection], and both read the
/// same active index back. Sell is not a service, so it gets no switcher
/// rather than a switcher with nothing selected.
///
/// Account is a destination of the shell but not a slot on the bar: the bar is
/// for the four things the customer came to do, and the account lives behind
/// the person button in the Store header, where it sits on every other screen
/// in the app. It is still [ShellTab.account] in the stack, so anything
/// calling [MainShell.goToShellTab] reaches it; the bar simply has no item
/// pointing at it, and highlights nothing while it is open.
///
/// Where the switcher sits is the classic layout's arrangement, kept so the two
/// layouts look the same: Store carries it inside its collapsing header, so it
/// scrolls away and leaves the search bar pinned, while Market and Repair get
/// the fixed [ServiceBar] above them.
class _OneBar extends StatelessWidget {
  final MainShellViewModel state;
  final MainShellViewModel vm;

  const _OneBar({required this.state, required this.vm});

  /// A service with the fixed switcher above it.
  Widget _withServiceBar(BuildContext context, Widget child) => Column(
    children: [
      ServiceBar(index: state.section, onSelect: vm.setSection),
      Expanded(
        child: MediaQuery.removePadding(
          context: context,
          removeTop: true,
          child: child,
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: LegacyColors.background,
    body: FadeIndexedStack(
      index: state.tabIndex,
      children: [
        // Passing onSelectSection is what makes the header render the switcher.
        ShopScreen(
          activeSection: state.section,
          onSelectSection: vm.setSection,
        ),
        _withServiceBar(context, const MarketScreen()),
        _withServiceBar(context, const RepairStartScreen()),
        const SellStartScreen(),
        const AccountScreen(),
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
  );
}

/// The original: a Home/Search/Profile bar, a segmented service switcher, and
/// a marketplace that brings a five-slot bar of its own.
class _Classic extends StatelessWidget {
  final MainShellViewModel state;
  final MainShellViewModel vm;

  const _Classic({required this.state, required this.vm});

  @override
  Widget build(BuildContext context) {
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
                const MarketScreen(classicBar: true),
                const RepairStartScreen(showAccountAction: true),
              ],
            ),
          ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: LegacyColors.background,
      body: FadeIndexedStack(
        index: state.classicTabIndex,
        children: [
          browse,
          const SearchScreen(key: ValueKey('shell-search'), showBack: false),
          const AccountScreen(),
        ],
      ),
      bottomNavigationBar: state.showClassicNav
          ? IconBottomNavigation(
              currentIndex: state.classicTabIndex,
              onSelect: vm.setClassicTab,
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
    );
  }
}
