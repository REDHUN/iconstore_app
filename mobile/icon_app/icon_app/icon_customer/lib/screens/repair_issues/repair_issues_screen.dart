import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../core/format.dart';
import '../../theme/theme.dart';
import '../login/login_screen.dart';
import '../repair_booking/repair_booking_screen.dart';
import '../repair_landing/widgets/repair_step_progress.dart';
import 'repair_issues_view_model.dart';
import 'widgets/repair_device_banner.dart';
import 'widgets/repair_price_tile.dart';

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

class _RepairIssuesView extends StatelessWidget {
  final String serviceMode;
  final String note;
  final int? storeId;

  const _RepairIssuesView({
    required this.serviceMode,
    required this.note,
    required this.storeId,
  });

  Widget _guaranteeCard(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
  ) => Container(
    width: 224,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    decoration: BoxDecoration(
      color: context.colors.mainBlock,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: context.colors.blockWell,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 18,
            color: context.colors.markOn(context.colors.blockWell),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: context.colors.textOnInverse,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: context.colors.textOnInverseMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Consumer<RepairIssuesViewModel>(
      builder: (context, vm, _) {
        final model = vm.model;
        final n = vm.selectedCount;
        final totalLabel = vm.total > 0 ? inr(vm.total) : 'Quote on visit';

        return Scaffold(
          backgroundColor: context.colors.pageGround,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageHeader('Select Services', back: true),
              const RepairStepProgress(
                step: 2,
                totalSteps: 3,
                label: "What's Wrong",
              ),
              Expanded(
                child: () {
                  if (vm.loading && model == null) {
                    return const SingleChildScrollView(
                      child: ShimmerDetail(showHero: false),
                    );
                  }
                  if (vm.error != null && model == null) {
                    return ErrorView(vm.error!, onRetry: vm.load);
                  }
                  if (model == null) return const SizedBox.shrink();

                  final prices = vm.repairPrices;
                  final unpricedIssues = vm.unpricedIssues;

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      14,
                      AppSpacing.page,
                      28,
                    ),
                    children: [
                      SizedBox(
                        height: 60,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _guaranteeCard(
                              context,
                              Icons.verified_user_outlined,
                              'Up to 6 Months Warranty',
                              'On every repair, every part tier',
                            ),
                            const SizedBox(width: 10),
                            _guaranteeCard(
                              context,
                              Icons.workspace_premium_outlined,
                              '100% Certified Parts',
                              'Pay only after the repair',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        "What's the issue?",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      RepairDeviceBanner(
                        model: model,
                        onChange: () => Navigator.maybePop(context),
                      ),
                      if (vm.unpriced.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        UnpricedIssuesNotice(unpriced: vm.unpriced),
                      ],
                      const SizedBox(height: 16),
                      if (prices.isEmpty && unpricedIssues.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Text(
                            'No repair services available yet.\nCall your nearest iCON store.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: context.colors.textSecondary,
                            ),
                          ),
                        ),
                      for (final raw in prices)
                        RepairPriceTile(
                          item: Map<String, dynamic>.from(raw as Map),
                          selected: vm.selectedPriceIds.contains(raw['id']),
                          onTap: () => vm.togglePrice(raw['id'] as int),
                        ),
                      if (unpricedIssues.isNotEmpty) ...[
                        if (prices.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
                            child: Text(
                              'More repair services (Quote after inspection)',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: context.colors.textSecondary,
                              ),
                            ),
                          ),
                        for (final raw in unpricedIssues)
                          RepairPriceTile(
                            item: Map<String, dynamic>.from(raw as Map),
                            selected: vm.selectedUnpricedIssueIds.contains(
                              raw['id'],
                            ),
                            onTap: () =>
                                vm.toggleUnpricedIssue(raw['id'] as int),
                          ),
                      ],
                    ],
                  );
                }(),
              ),
            ],
          ),
          bottomNavigationBar: model == null
              ? null
              : TotalBar(
                  label: n == 1 ? '1 repair' : '$n repairs',
                  amount: n == 0 ? 'Select service' : totalLabel,
                  action: 'Continue',
                  onPressed: n == 0
                      ? null
                      : () async {
                          if (!await ensureLoggedIn(context) ||
                              !context.mounted) {
                            return;
                          }
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => RepairBookingScreen(
                                model: model,
                                prices: vm.selectedPrices,
                                unpricedIssues: vm.selectedUnpriced,
                                initialMode: serviceMode,
                                initialNote: note,
                                initialStoreId: storeId,
                              ),
                            ),
                          );
                        },
                ),
        );
      },
    );
  }
}
