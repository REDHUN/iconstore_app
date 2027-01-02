import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/open_pages.dart';
import '../../common/widgets/common.dart';
import '../../common/widgets/design/icon_states.dart';
import '../../common/widgets/request_widgets.dart';
import '../../theme/theme.dart';
import '../../ui/components/app_pressable.dart';
import '../../ui/components/drawing.dart';
import '../shell/widgets/sky_sheet_page.dart';
import 'sell_request_detail_view_model.dart';
import 'widgets/sell_request_detail_card.dart';
import 'widgets/sell_request_steps.dart';

class SellRequestDetail extends StatelessWidget {
  final int id;
  final bool justBooked;

  const SellRequestDetail({
    super.key,
    required this.id,
    this.justBooked = false,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SellRequestDetailViewModel(id: id)..load(),
      child: LivePage(
        model: NewsModel.sellRequest,
        id: (_) => id,
        refresh: (context) =>
            context.read<SellRequestDetailViewModel>().refresh(),
        child: _SellRequestDetailView(justBooked: justBooked),
      ),
    );
  }
}

class _SellRequestDetailView extends StatelessWidget {
  final bool justBooked;

  const _SellRequestDetailView({required this.justBooked});

  Future<void> _handleCancel(
    BuildContext context,
    SellRequestDetailViewModel vm,
  ) async {
    if (!await confirmCancelRequest(context, 'Cancel this sell request?')) {
      return;
    }
    final res = await vm.cancel();
    if (!res.success && context.mounted && res.error != null) {
      showMessage(context, res.error!);
    }
  }

  @override
  Widget build(BuildContext context) => Consumer<SellRequestDetailViewModel>(
    builder: (context, vm, _) => SkySheetPage(
      title: (_, ink) => SkyTitle(
        'Sell request',
        under: vm.request?['name']?.toString(),
        ink: ink,
      ),
      child: _body(context, vm),
    ),
  );

  Widget _body(BuildContext context, SellRequestDetailViewModel vm) {
    if (vm.loading && vm.request == null) {
      return const IconSkeletonLoader(IconSkeleton.list);
    }
    if (vm.error != null && vm.request == null) {
      return IconErrorState(error: vm.error, onRetry: vm.load);
    }
    final request = vm.request!;
    final cancelled = request['state'] == 'cancel';
    return ListView(
      padding: SkySheetPage.sides(context).copyWith(
        top: AppSell.pageTop,
        bottom: AppSell.pageFoot + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        if (justBooked && !cancelled) ...[
          SellBookedCard(request: request),
          const SizedBox(height: AppSell.cardsGap),
        ],
        cancelled
            ? SellCancelledCard(
                label: '${request['state_label'] ?? 'Cancelled'}',
              )
            : SellSteps(request: request),
        const SizedBox(height: AppSell.cardsGap),
        SellRequestDetailCard(request: request),
        if (request['can_cancel'] == true) ...[
          const SizedBox(height: AppSell.cardsGap),
          _Cancel(
            onTap: vm.cancelling ? null : () => _handleCancel(context, vm),
          ),
        ],
      ],
    );
  }
}

class _Cancel extends StatelessWidget {
  /// Null while the shop is being told.
  final VoidCallback? onTap;

  const _Cancel({required this.onTap});

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: onTap,
    semanticLabel: 'Cancel request',
    child: Opacity(
      opacity: onTap == null ? AppSell.closed : 1,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSell.cancel),
        alignment: Alignment.center,
        decoration: softCard(context, AppSell.cardR),
        child: Text(
          'Cancel request',
          style: AppSell.cancelWords(context.text, context.colors.danger),
        ),
      ),
    ),
  );
}
