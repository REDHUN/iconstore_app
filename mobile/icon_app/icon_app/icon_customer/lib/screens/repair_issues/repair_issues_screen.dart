import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../core/format.dart';
import '../../theme/theme.dart';
import '../../ui/components/amount_bar.dart';
import '../login/login_screen.dart';
import '../repair_booking/repair_booking_screen.dart';
import '../repair_landing/widgets/repair_card.dart';
import '../repair_landing/widgets/repair_step_page.dart';
import 'repair_issues_view_model.dart';
import 'widgets/repair_about.dart';
import 'widgets/repair_device_banner.dart';
import 'widgets/repair_price_tile.dart';

/// The second step: what has to be repaired, and what it costs.
class RepairIssuesScreen extends StatelessWidget {
  final int modelId;
  final List<int> preselectedIssueIds;
  final String serviceMode;
  final String note;
  final int? storeId;
  final Map<int, String> issueNames;

  const RepairIssuesScreen({
    super.key,
    required this.modelId,
    this.preselectedIssueIds = const [],
    this.serviceMode = 'doorstep',
    this.note = '',
    this.storeId,
    this.issueNames = const {},
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => RepairIssuesViewModel(
        modelId: modelId,
        preselectedIssueIds: preselectedIssueIds,
        issueNames: issueNames,
      )..load(),
      child: _RepairIssuesView(
        serviceMode: serviceMode,
        note: note,
        storeId: storeId,
      ),
    );
  }
}

class _RepairIssuesView extends StatefulWidget {
  final String serviceMode;
  final String note;
  final int? storeId;

  const _RepairIssuesView({
    required this.serviceMode,
    required this.note,
    required this.storeId,
  });

  @override
  State<_RepairIssuesView> createState() => _RepairIssuesViewState();
}

class _RepairIssuesViewState extends State<_RepairIssuesView> {
  /// On the service that was chosen on the way here and has no price.
  final _chosen = GlobalKey();
  bool _shown = false;

  /// Scrolls to it, once, unless it is on the screen already.
  void _showChosen() {
    final chosen = _chosen.currentContext;
    if (!mounted || chosen == null) return;
    final row = chosen.findRenderObject()!;
    final position = Scrollable.of(chosen).position;
    final end = RenderAbstractViewport.of(row).getOffsetToReveal(row, 1).offset;
    if (end <= position.pixels) return;
    Scrollable.ensureVisible(
      chosen,
      alignment: AppRepair.showAt,
      duration: AppMotion.of(context, AppMotion.standard),
      curve: AppMotion.curve,
    );
  }

  Future<void> _continue(RepairIssuesViewModel vm) async {
    if (!await ensureLoggedIn(context) || !mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RepairBookingScreen(
          model: vm.model!,
          prices: vm.selectedPrices,
          unpricedIssues: vm.selectedUnpriced,
          initialMode: widget.serviceMode,
          initialNote: widget.note,
          initialStoreId: widget.storeId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Consumer<RepairIssuesViewModel>(
    builder: (context, vm, _) {
      final model = vm.model;
      final n = vm.selectedCount;
      if (model != null && !_shown) {
        _shown = true;
        WidgetsBinding.instance.addPostFrameCallback((_) => _showChosen());
      }
      return RepairStepPage(
        title: 'Select Services',
        step: 2,
        label: "What's Wrong",
        bar: model == null
            ? null
            : AmountBar(
                label: vm.countLabel,
                amount: n == 0
                    ? 'Select service'
                    : vm.total > 0
                    ? inr(vm.total)
                    : 'Quote on visit',
                action: 'Continue',
                onPressed: n == 0 ? null : () => _continue(vm),
              ),
        child: model != null
            ? _services(context, vm, model)
            : vm.loading
            ? const SingleChildScrollView(child: ShimmerDetail(showHero: false))
            : vm.error != null
            ? ErrorView(vm.error!, onRetry: vm.load)
            : const SizedBox.shrink(),
      );
    },
  );

  Widget _services(
    BuildContext context,
    RepairIssuesViewModel vm,
    Map<String, dynamic> model,
  ) {
    final priced = vm.repairPrices;
    final toQuote = vm.unpricedIssues;

    return SingleChildScrollView(
      padding: RepairStepPage.sides(
        context,
      ).copyWith(top: AppRepair.pagePadTop, bottom: AppRepair.pageFoot),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              "What's the issue?",
              style: AppRepair.heading(context.text),
            ),
          ),
          const SizedBox(height: AppRepair.headingGap),
          RepairDeviceBanner(
            model: model,
            onChange: () => Navigator.maybePop(context),
          ),
          for (final (i, raw) in priced.indexed) ...[
            SizedBox(
              height: i == 0 ? AppRepair.firstCardTop : AppRepair.cardGap,
            ),
            RepairPriceTile(
              line: RepairLine(Map<String, dynamic>.from(raw as Map)),
              selected: vm.selectedPriceIds.contains(raw['id']),
              onTap: () => vm.togglePrice(raw['id'] as int),
            ),
          ],
          if (priced.isEmpty && toQuote.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s32),
              child: Text(
                'No repair services available yet.\nCall your nearest iCON store.',
                textAlign: TextAlign.center,
                style: AppRepair.hint(context.text),
              ),
            ),
          const SizedBox(height: AppRepair.promiseTop),
          const RepairPromises(),
          if (toQuote.isNotEmpty) ...[
            const SizedBox(height: AppRepair.quotesTop),
            if (priced.isNotEmpty)
              Semantics(
                header: true,
                child: Text(
                  'More repair services',
                  style: AppRepair.subheading(context.text),
                ),
              ),
            Text(
              'Quote after inspection',
              style: AppRepair.under(context.text),
            ),
            const SizedBox(height: AppRepair.quotesGap),
            RepairCard(
              radius: AppRepair.flowCardR,
              child: ClipRRect(
                borderRadius: AppRepair.flowCardR,
                child: Column(
                  children: [
                    for (final (i, raw) in toQuote.indexed) ...[
                      if (i > 0)
                        SizedBox(
                          height: AppSize.hairline,
                          width: double.infinity,
                          child: ColoredBox(color: context.market.rule),
                        ),
                      RepairQuoteRow(
                        key: raw['id'] == vm.chosenWithoutPrice
                            ? _chosen
                            : null,
                        line: RepairLine(Map<String, dynamic>.from(raw as Map)),
                        selected: vm.selectedUnpricedIssueIds.contains(
                          raw['id'],
                        ),
                        onTap: () => vm.toggleUnpricedIssue(raw['id'] as int),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
