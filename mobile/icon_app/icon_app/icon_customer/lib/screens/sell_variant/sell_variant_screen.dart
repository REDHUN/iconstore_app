import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../state/cart_state.dart';
import '../../theme/theme.dart';
import '../../ui/components/components.dart';
import '../sell_questions/sell_questions_screen.dart';
import 'sell_variant_view_model.dart';
import 'widgets/sell_variant_header.dart';

class SellVariantScreen extends StatelessWidget {
  final int modelId;
  final bool exchangeMode;

  const SellVariantScreen({
    super.key,
    required this.modelId,
    this.exchangeMode = false,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SellVariantViewModel(modelId: modelId)..load(),
      child: _SellVariantView(exchangeMode: exchangeMode),
    );
  }
}

class _SellVariantView extends StatefulWidget {
  final bool exchangeMode;

  const _SellVariantView({required this.exchangeMode});

  @override
  State<_SellVariantView> createState() => _SellVariantViewState();
}

class _SellVariantViewState extends State<_SellVariantView> {
  /// The storage picked, by index into the model's variants.
  ///
  /// The list used to push straight through on a tap, which gave the seller
  /// no moment to compare the three prices they had just been shown. Choosing
  /// and then continuing is one more tap and one fewer surprise.
  int _chosen = 0;

  Future<void> _continue(
    BuildContext context,
    Map<String, dynamic> model,
    Map<String, dynamic> variant,
  ) async {
    final res = await Navigator.push<ExchangeSelection>(
      context,
      MaterialPageRoute(
        builder: (_) => SellQuestionsScreen(
          model: model,
          variant: variant,
          exchangeMode: widget.exchangeMode,
        ),
      ),
    );
    if (widget.exchangeMode && res != null && context.mounted) {
      Navigator.pop(context, res);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Consumer<SellVariantViewModel>(
      builder: (context, vm, _) {
        final model = vm.model;
        final variants = [
          for (final raw in (model?['variants'] as List?) ?? const [])
            Map<String, dynamic>.from(raw as Map),
        ];
        final chosen = variants.isEmpty
            ? null
            : variants[_chosen.clamp(0, variants.length - 1)];

        return Scaffold(
          backgroundColor: colors.pageGround,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageHeader(
                'Choose variant',
                eyebrow: 'Step 2 of 4',
                back: true,
                navy: true,
                bottom: StepProgress(
                  labels: StepProgress.sell,
                  currentIndex: 1,
                ),
              ),
              Expanded(
                child: () {
                  if (vm.loading && model == null) {
                    return const SingleChildScrollView(child: ShimmerDetail());
                  }
                  if (vm.error != null && model == null) {
                    return ErrorView(vm.error!, onRetry: vm.load);
                  }
                  if (model == null) return const SizedBox.shrink();

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      0,
                      AppSpacing.page,
                      AppSpacing.s32,
                    ),
                    children: [
                      SellVariantHeader(
                        model: model,
                        onChange: () => Navigator.maybePop(context),
                      ),
                      const SizedBox(height: AppSpacing.s24),
                      Row(
                        children: [
                          const Expanded(child: Eyebrow('Storage')),
                          // Where to find it, next to the question rather
                          // than in a help sheet: a seller who does not know
                          // their storage is looking at this row now.
                          Icon(
                            Icons.info_outline_rounded,
                            size: AppSize.iconSm,
                            color: colors.textTertiary,
                          ),
                          const SizedBox(width: AppSpacing.s4),
                          Flexible(
                            child: Text(
                              'Settings \u203a General \u203a About',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.caption,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s12),
                      for (var i = 0; i < variants.length; i++)
                        SellVariantTile(
                          variant: variants[i],
                          selected: i == _chosen,
                          onTap: () {
                            AppHaptics.tap();
                            setState(() => _chosen = i);
                          },
                        ),
                    ],
                  );
                }(),
              ),
            ],
          ),
          bottomNavigationBar: chosen == null
              ? null
              : BottomAction(
                  child: PrimaryButton(
                    label: 'Continue with ${SellVariantTile.labelOf(chosen)}',
                    icon: Icons.arrow_forward_rounded,
                    iconTrailing: true,
                    onPressed: () => _continue(context, model!, chosen),
                  ),
                ),
        );
      },
    );
  }
}
