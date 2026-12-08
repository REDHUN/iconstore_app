import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/booking_fields.dart';
import '../../common/widgets/common.dart';
import '../../common/widgets/design/icon_primitives.dart';
import '../../core/colors/app_colors.dart';
import '../../core/design.dart';
import '../account/account_screen.dart';
import '../login/login_screen.dart';
import '../repair_brand/repair_select_brand_screen.dart';
import '../repair_model/repair_select_model_screen.dart';
import '../repairs/repairs_screen.dart';
import 'repair_landing_view_model.dart';
import 'widgets/repair_issue_grid.dart';
import 'widgets/repair_phone_picker.dart';
import 'widgets/repair_place_selector.dart';
import 'widgets/repair_step_header.dart';

class RepairStartScreen extends StatelessWidget {
  /// Classic navigation only: Account is a bottom-bar destination in the
  /// one-bar layout, so the header icon would be a second route to it.
  final bool showAccountAction;

  const RepairStartScreen({super.key, this.showAccountAction = false});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => RepairLandingViewModel()..init(),
      child: _RepairLandingView(showAccountAction: showAccountAction),
    );
  }
}

class _RepairLandingView extends StatefulWidget {
  final bool showAccountAction;

  const _RepairLandingView({required this.showAccountAction});

  @override
  State<_RepairLandingView> createState() => _RepairLandingViewState();
}

class _RepairLandingViewState extends State<_RepairLandingView> {
  final _step1Key = GlobalKey();
  final _step2Key = GlobalKey();
  final _step3Key = GlobalKey();

  void _scrollToKey(GlobalKey key) {
    final target = key.currentContext;
    if (target == null) return;
    AppHaptics.tap();
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      alignment: 0.1,
    );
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
    if (!vm.hasPlace) {
      _scrollToKey(_step3Key);
      return;
    }
    AppHaptics.tap();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RepairSelectBrandScreen(
          initialBrands: vm.brands,
          preselectedIssueIds: issueId != null ? [issueId] : const [],
          issueNames: vm.issueNames,
          serviceMode: vm.mode,
          note: vm.note,
          storeId: vm.storeId,
        ),
      ),
    );
  }

  void _openBrandModels(Map<String, dynamic> brand) {
    final vm = context.read<RepairLandingViewModel>();
    if (!vm.hasPlace) {
      _scrollToKey(_step3Key);
      return;
    }
    AppHaptics.tap();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RepairSelectModelScreen(
          brand: brand,
          allBrands: vm.brands,
          preselectedIssueIds: const [],
          issueNames: vm.issueNames,
          serviceMode: vm.mode,
          note: vm.note,
          storeId: vm.storeId,
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final d = IconDesign.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        IconSpace.screen,
        IconSpace.md,
        IconSpace.screen,
        4,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              'Repair',
              style: IconType.page.copyWith(color: d.textPrimary),
            ),
          ),
          IconActionButton(
            Icons.receipt_long_outlined,
            tooltip: 'My repairs',
            onTap: () => _openMyRepairs(context),
          ),
          // Classic navigation only: Account is a bottom-bar destination in
          // the one-bar layout, so the icon would be a second route to it.
          if (widget.showAccountAction)
            IconActionButton(
              Icons.person_outline_rounded,
              tooltip: 'Account',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AccountScreen()),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RepairLandingViewModel>(
      builder: (context, vm, _) => Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: ListView(
            controller: vm.scrollController,
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              _buildHeader(context),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RepairStepHeader(
                      stepKey: _step1Key,
                      number: 1,
                      title: 'What needs fixing?',
                      hint: 'Tap a service or pick a brand below.',
                    ),
                    const SizedBox(height: 14),
                    RepairIssueGrid(
                      loading: vm.issuesLoading,
                      error: vm.issuesError,
                      issues: vm.issues,
                      onTapIssue: (id) => _openAllBrands(issueId: id),
                      onRetry: vm.loadIssues,
                    ),
                    const SizedBox(height: 12),
                    RepairDescribeButton(note: vm.note, onTap: _editNote),
                    const SizedBox(height: 28),
                    RepairStepHeader(
                      stepKey: _step2Key,
                      number: 2,
                      title: 'Top Brands',
                      hint: 'Choose your phone brand to see series and models.',
                    ),
                    const SizedBox(height: 14),
                    RepairTopBrandsGrid(
                      loading: vm.brandsLoading,
                      error: vm.brandsError,
                      brands: vm.brands,
                      onTapBrand: _openBrandModels,
                      onViewMore: _openAllBrands,
                      onRetry: vm.loadBrands,
                    ),
                    const SizedBox(height: 28),
                    RepairStepHeader(
                      stepKey: _step3Key,
                      number: 3,
                      title: 'Where should we fix it?',
                      done: vm.hasPlace,
                    ),
                    const SizedBox(height: 14),
                    RepairPlaceSelector(
                      mode: vm.mode,
                      onSelectMode: vm.setMode,
                    ),
                    if (vm.mode == 'store') ...[
                      const SizedBox(height: 14),
                      StorePicker(
                        service: 'repair',
                        selected: vm.storeId,
                        onChanged: vm.setStoreId,
                      ),
                    ],
                    const SizedBox(height: 22),
                    const HowRepairWorksCard(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
