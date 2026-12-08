import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../core/colors/app_colors.dart';
import '../../state/cart_state.dart';
import '../sell_quote/sell_quote_screen.dart';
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
          exchangeMode: exchangeMode,
        ),
      ),
    );
    if (exchangeMode && selection != null && context.mounted) {
      Navigator.pop(context, selection);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SellQuestionsViewModel>(
      builder: (context, vm, _) => Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              'Tell us about your phone',
              eyebrow: 'Step 3 of 4 · ${model['display_name']}',
              back: true,
              bottom: const StepProgress(step: 3),
            ),
            Expanded(
              child: vm.loading && vm.questions.isEmpty
                  ? const ShimmerList(
                      count: 4,
                      itemHeight: 110,
                      showAvatar: false,
                    )
                  : vm.error != null && vm.questions.isEmpty
                  ? ErrorView(vm.error!, onRetry: vm.load)
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(bottom: 14, left: 2),
                          child: Text(
                            'Answer honestly to get an accurate price.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                        for (final raw in vm.questions)
                          SellQuestionCard(
                            question: Map<String, dynamic>.from(raw as Map),
                            selectedSingleId: vm.singleAnswers[raw['id']],
                            selectedMultiIds: vm.multiAnswers,
                            onSelect: (single, qId, oId) => single
                                ? vm.selectSingle(qId, oId)
                                : vm.toggleMulti(oId),
                          ),
                      ],
                    ),
            ),
          ],
        ),
        bottomNavigationBar: BottomAction(
          child: FilledButton(
            onPressed: vm.busy ? null : () => _getPrice(context),
            child: Text(vm.busy ? 'Calculating...' : 'Get my price'),
          ),
        ),
      ),
    );
  }
}
