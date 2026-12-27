import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../core/format.dart';
import '../../state/cart_state.dart';
import '../../theme/theme.dart';
import '../repair_landing/widgets/repair_step_page.dart';
import '../sell_quote/sell_quote_screen.dart';
import '../sell_start/widgets/sell_bar.dart';
import 'sell_questions_view_model.dart';
import 'widgets/sell_question_card.dart';

class SellQuestionsScreen extends StatelessWidget {
  final Map<String, dynamic> model;
  final Map<String, dynamic> variant;
  final bool exchangeMode;

  const SellQuestionsScreen({
    super.key,
    required this.model,
    required this.variant,
    this.exchangeMode = false,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SellQuestionsViewModel(
        modelId: model['id'] as int,
        variantId: variant['id'] as int,
      )..load(),
      child: _SellQuestionsView(
        model: model,
        variant: variant,
        exchangeMode: exchangeMode,
      ),
    );
  }
}

class _SellQuestionsView extends StatelessWidget {
  final Map<String, dynamic> model;
  final Map<String, dynamic> variant;
  final bool exchangeMode;

  const _SellQuestionsView({
    required this.model,
    required this.variant,
    required this.exchangeMode,
  });

  Future<void> _getPrice(BuildContext context) async {
    final vm = context.read<SellQuestionsViewModel>();
    final reasons = vm.reasons;
    final res = await vm.getPrice();
    if (!context.mounted) return;
    if (res.validationError != null) {
      showMessage(context, res.validationError!);
      return;
    }
    if (res.error != null) {
      showMessage(context, res.error!);
      return;
    }
    if (res.quote == null) return;
    final selection = await Navigator.push<ExchangeSelection>(
      context,
      MaterialPageRoute(
        builder: (_) => SellQuoteScreen(
          model: model,
          variant: variant,
          quote: res.quote!,
          optionIds: res.optionIds,
          reasons: reasons,
          exchangeMode: exchangeMode,
        ),
      ),
    );
    if (exchangeMode && selection != null && context.mounted) {
      Navigator.pop(context, selection);
    }
  }

  /// "iPhone 16e · 128 GB".
  String get _phone {
    final brand = model['brand'];
    final name = withoutBrand(
      '${model['display_name']}',
      brand is Map ? brand['name'] : null,
    );
    return '$name \u00b7 ${variant['name']}';
  }

  @override
  Widget build(BuildContext context) => Consumer<SellQuestionsViewModel>(
    builder: (context, vm, _) {
      final empty = vm.questions.isEmpty;
      final ready = vm.complete;

      return RepairStepPage(
        title: 'Tell us about your phone',
        step: 3,
        steps: AppSell.steps,
        label: 'Condition',
        about: _phone,
        bar: empty
            ? null
            : SellBar(
                // The button says what is standing in the way rather than
                // sitting there greyed out and silent.
                label: ready
                    ? 'Get my price'
                    : 'Answer ${vm.remaining} more to see your price',
                busy: vm.busy,
                onPressed: ready && !vm.busy ? () => _getPrice(context) : null,
              ),
        child: vm.loading && empty
            ? const ShimmerList(count: 4, itemHeight: 110, showAvatar: false)
            : vm.error != null && empty
            ? ErrorView(vm.error!, onRetry: vm.load)
            : ListView(
                padding: RepairStepPage.sides(context).copyWith(
                  top: AppSell.pageTop,
                  bottom:
                      AppSell.pageFoot + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Answer honestly for an accurate price.',
                          style: AppSell.intro(context.text),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      // How far through they are, next to the instruction rather
                      // than only in the button: a seller on question five wants
                      // to know that five is nearly the end.
                      _Answered(
                        answered: vm.answered,
                        total: vm.required_.length,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSell.introGap),
                  for (final (i, raw) in vm.questions.indexed) ...[
                    if (i > 0) const SizedBox(height: AppSell.gap),
                    SellQuestionCard(
                      question: Map<String, dynamic>.from(raw as Map),
                      selectedSingleId: vm.singleAnswers[raw['id']],
                      selectedMultiIds: vm.multiAnswers,
                      onSelect: (single, qId, oId) => single
                          ? vm.selectSingle(qId, oId)
                          : vm.toggleMulti(oId),
                    ),
                  ],
                ],
              ),
      );
    },
  );
}

class _Answered extends StatelessWidget {
  final int answered;
  final int total;

  const _Answered({required this.answered, required this.total});

  @override
  Widget build(BuildContext context) => total == 0
      ? const SizedBox.shrink()
      : Semantics(
          container: true,
          liveRegion: true,
          label: '$answered of $total answered',
          excludeSemantics: true,
          child: Text(
            '$answered of $total',
            style: AppSell.count(context.text),
          ),
        );
}
