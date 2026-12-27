import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../state/cart_state.dart';
import '../../theme/theme.dart';
import '../../ui/components/components.dart';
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

  @override
  Widget build(BuildContext context) {
    return Consumer<SellQuestionsViewModel>(
      builder: (context, vm, _) {
        final colors = context.colors;
        final text = context.text;
        final empty = vm.questions.isEmpty;
        final ready = vm.complete;

        return Scaffold(
          backgroundColor: colors.pageGround,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                'Tell us about your phone',
                eyebrow:
                    'Step 3 of 4 \u00b7 ${model['display_name']} \u00b7 '
                    '${variant['name']}',
                back: true,
                navy: true,
                bottom: const StepProgress(
                  labels: StepProgress.sell,
                  currentIndex: 2,
                ),
              ),
              Expanded(
                child: vm.loading && empty
                    ? const ShimmerList(
                        count: 4,
                        itemHeight: 110,
                        showAvatar: false,
                      )
                    : vm.error != null && empty
                    ? ErrorView(vm.error!, onRetry: vm.load)
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          0,
                          AppSpacing.page,
                          AppSpacing.s32,
                        ),
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Answer honestly for an accurate price.',
                                  style: text.body,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.s8),
                              // How far through they are, next to the
                              // instruction rather than only in the button:
                              // a seller on question five wants to know that
                              // five is nearly the end.
                              _AnsweredPill(
                                answered: vm.answered,
                                total: vm.required_.length,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.s16),
                          // One card of ruled rows, not a card per question:
                          // six boxes stacked make six separate forms out of
                          // what is one.
                          AppCard(
                            padding: EdgeInsets.zero,
                            radius: AppRadius.panel,
                            child: Column(
                              children: [
                                for (
                                  var i = 0;
                                  i < vm.questions.length;
                                  i++
                                ) ...[
                                  if (i > 0)
                                    Divider(
                                      height: AppSize.hairline,
                                      color: colors.borderHairline,
                                    ),
                                  SellQuestionCard(
                                    question: Map<String, dynamic>.from(
                                      vm.questions[i] as Map,
                                    ),
                                    selectedSingleId:
                                        vm.singleAnswers[vm.questions[i]['id']],
                                    selectedMultiIds: vm.multiAnswers,
                                    onSelect: (single, qId, oId) => single
                                        ? vm.selectSingle(qId, oId)
                                        : vm.toggleMulti(oId),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
          bottomNavigationBar: empty
              ? null
              : BottomAction(
                  child: PrimaryButton(
                    // The button says what is standing in the way rather than
                    // sitting there greyed out and silent.
                    label: ready
                        ? 'Get my price'
                        : 'Answer ${vm.remaining} more to see your price',
                    busy: vm.busy,
                    onPressed: ready && !vm.busy
                        ? () => _getPrice(context)
                        : null,
                  ),
                ),
        );
      },
    );
  }
}

class _AnsweredPill extends StatelessWidget {
  final int answered;
  final int total;

  const _AnsweredPill({required this.answered, required this.total});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (total == 0) return const SizedBox.shrink();

    return Semantics(
      liveRegion: true,
      label: '$answered of $total answered',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s12,
            vertical: AppSpacing.s4 + 2,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadius.chipR,
            border: Border.all(color: colors.border, width: AppSize.hairline),
          ),
          child: Text('$answered / $total', style: context.text.caption),
        ),
      ),
    );
  }
}
