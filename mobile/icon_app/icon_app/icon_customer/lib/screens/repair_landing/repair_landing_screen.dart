import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/design/header_art.dart';
import '../../core/di/service_locator.dart';
import '../../state/store_header.dart';
import '../../theme/theme.dart';
import '../account/account_screen.dart';
import '../login/login_screen.dart';
import '../repair_brand/repair_select_brand_screen.dart';
import '../repair_model/repair_select_model_screen.dart';
import '../repairs/repairs_screen.dart';
import '../shell/widgets/market_sky.dart';
import 'repair_landing_view_model.dart';
import 'widgets/repair_card.dart';
import 'widgets/repair_issue_grid.dart';
import 'widgets/repair_phone_picker.dart';
import 'widgets/repair_place_selector.dart';
import 'widgets/repair_top.dart';

class RepairStartScreen extends StatelessWidget {
  /// Classic navigation only: Account is a bottom-bar destination in the
  /// one-bar layout, so the header icon would be a second route to it.
  final bool showAccountAction;

  /// Which of Store, Marketplace and Repair is open, and who is told when
  /// another is tapped. Without the second there are no such tabs over the page.
  final int activeSection;
  final ValueChanged<int>? onSelectSection;

  const RepairStartScreen({
    super.key,
    this.showAccountAction = false,
    this.activeSection = 2,
    this.onSelectSection,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => RepairLandingViewModel()..init(),
      child: _RepairLandingView(
        showAccountAction: showAccountAction,
        tabs: onSelectSection == null
            ? null
            : (open: activeSection, onSelect: onSelectSection!),
      ),
    );
  }
}

class _RepairLandingView extends StatefulWidget {
  final bool showAccountAction;
  final MarketTabs? tabs;

  const _RepairLandingView({required this.showAccountAction, this.tabs});

  @override
  State<_RepairLandingView> createState() => _RepairLandingViewState();
}

class _RepairLandingViewState extends State<_RepairLandingView> {
  /// Whether the tabs have gone up behind the clock.
  final _tabsGone = ValueNotifier(false);
  late final ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    _scroll = context.read<RepairLandingViewModel>().scrollController
      ..addListener(_follow);
  }

  @override
  void dispose() {
    _scroll.removeListener(_follow);
    _tabsGone.dispose();
    super.dispose();
  }

  void _follow() {
    // The list can also be moved while it is being laid out. Nothing may be
    // rebuilt then.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _look());
    } else {
      _look();
    }
  }

  void _look() {
    if (!mounted || !_scroll.hasClients) return;
    final top = MediaQuery.paddingOf(context).top;
    _tabsGone.value =
        _scroll.offset >
        (widget.tabs == null ? 0 : MarketSky.tabsFoot(context) - top);
  }

  Future<void> _openMyRepairs(BuildContext context) async {
    if (!await ensureLoggedIn(context) || !context.mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RepairsScreen()),
    );
  }

  Future<void> _editNote() async {
    final vm = context.read<RepairLandingViewModel>();
    final saved = await showRepairNoteSheet(context, initialNote: vm.note);
    if (saved != null && mounted) vm.setNote(saved);
  }

  void _openAllBrands({int? issueId}) {
    final vm = context.read<RepairLandingViewModel>();
    AppHaptics.tap();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RepairSelectBrandScreen(
          initialBrands: vm.brands,
          preselectedIssueIds: issueId != null ? [issueId] : const [],
          issueNames: vm.issueNames,
          issues: vm.issues,
          serviceMode: vm.mode,
          note: vm.note,
          storeId: vm.storeId,
        ),
      ),
    );
  }

  void _openBrandModels(Map<String, dynamic> brand) {
    final vm = context.read<RepairLandingViewModel>();
    AppHaptics.tap();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RepairSelectModelScreen(
          brand: brand,
          allBrands: vm.brands,
          preselectedIssueIds: const [],
          issueNames: vm.issueNames,
          issues: vm.issues,
          serviceMode: vm.mode,
          note: vm.note,
          storeId: vm.storeId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: resolve<StoreHeader>(),
    builder: (context, header, _) {
      final look = headerLookOf(header, context.colors);
      final ground = MarketSky.ground(context, look);
      return Scaffold(
        backgroundColor: ground,
        body: ValueListenableBuilder(
          valueListenable: _tabsGone,
          builder: (context, gone, page) =>
              AnnotatedRegion<SystemUiOverlayStyle>(
                // The clock and the signal: dark on a light sky and on the page.
                value:
                    (gone || widget.tabs == null || MarketSky.isLight(look)
                            ? SystemUiOverlayStyle.dark
                            : SystemUiOverlayStyle.light)
                        .copyWith(statusBarColor: AppPalette.transparent),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    page!,
                    // Nothing scrolls through the clock.
                    if (gone)
                      Align(
                        alignment: Alignment.topCenter,
                        child: ColoredBox(
                          color: ground,
                          child: SizedBox(
                            width: double.infinity,
                            height: MediaQuery.paddingOf(context).top,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          child: _page(context, look),
        ),
      );
    },
  );

  Widget _page(BuildContext context, HeaderLook? look) {
    final inset = MediaQuery.paddingOf(context);
    final side = EdgeInsets.only(
      left: AppSpacing.page + inset.left,
      right: AppSpacing.page + inset.right,
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        MarketSky(look: look, tabs: widget.tabs, scroll: _scroll),
        Consumer<RepairLandingViewModel>(
          builder: (context, vm, _) => ListView(
            controller: vm.scrollController,
            padding: EdgeInsets.only(bottom: AppRepair.pageFoot + inset.bottom),
            children: [
              MarketTabRow(
                look: look,
                tabs: widget.tabs,
                child: Padding(
                  padding: side,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      RepairTitle(
                        onRepairs: () => _openMyRepairs(context),
                        onAccount: widget.showAccountAction
                            ? () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const AccountScreen(),
                                ),
                              )
                            : null,
                      ),
                      const RepairQuestion(),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: side,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _services(context, vm),
                    const SizedBox(height: AppRepair.sectionTop),
                    Semantics(
                      header: true,
                      child: Text(
                        'Top Brands',
                        style: AppRepair.section(context.text),
                      ),
                    ),
                    const SizedBox(height: AppRepair.sectionHintTop),
                    Text(
                      'Choose your phone brand to see series and models.',
                      style: AppRepair.hint(context.text),
                    ),
                    const SizedBox(height: AppRepair.sectionGap),
                    RepairTopBrandsGrid(
                      loading: vm.brandsLoading,
                      error: vm.brandsError,
                      brands: vm.brands,
                      onTapBrand: _openBrandModels,
                      onViewMore: _openAllBrands,
                      onRetry: vm.loadBrands,
                    ),
                    const SizedBox(height: AppRepair.howTop),
                    const HowRepairWorksCard(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _services(BuildContext context, RepairLandingViewModel vm) =>
      RepairCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RepairIssueGrid(
              loading: vm.issuesLoading,
              error: vm.issuesError,
              issues: vm.issues,
              onTapIssue: (id) => _openAllBrands(issueId: id),
              onRetry: vm.loadIssues,
            ),
            Container(
              height: AppSize.hairline,
              margin: const EdgeInsets.symmetric(
                horizontal: AppRepair.ruleSide,
              ),
              color: context.market.rule,
            ),
            RepairDescribeButton(note: vm.note, onTap: _editNote),
          ],
        ),
      );
}
