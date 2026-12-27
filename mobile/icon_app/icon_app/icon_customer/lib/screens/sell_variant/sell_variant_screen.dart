import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../state/cart_state.dart';
import '../../theme/theme.dart';
import '../../ui/components/app_glyph.dart';
import '../repair_landing/widgets/repair_step_page.dart';
import '../sell_questions/sell_questions_screen.dart';
import '../sell_start/widgets/sell_bar.dart';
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

  /// Where the phone says how much storage it has. It is only there on an iPhone.
  static bool _isApple(Map<String, dynamic> model) {
    final brand = model['brand'];
    final name = brand is Map ? brand['name'] : null;
    return '${name ?? model['display_name'] ?? ''}'
            .trim()
            .toLowerCase()
            .split(' ')
            .first ==
        'apple';
  }

  @override
  Widget build(BuildContext context) => Consumer<SellVariantViewModel>(
    builder: (context, vm, _) {
      final model = vm.model;
      final variants = [
        for (final raw in (model?['variants'] as List?) ?? const [])
          Map<String, dynamic>.from(raw as Map),
      ];
      final chosen = variants.isEmpty
          ? null
          : variants[_chosen.clamp(0, variants.length - 1)];

      return RepairStepPage(
        title: 'Choose variant',
        step: 2,
        steps: AppSell.steps,
        label: 'Model',
        bar: chosen == null
            ? null
            : SellBar(
                label: 'Continue with ${SellVariantTile.labelOf(chosen)}',
                arrow: true,
                onPressed: () => _continue(context, model!, chosen),
              ),
        child: vm.loading && model == null
            ? const SingleChildScrollView(child: ShimmerDetail())
            : vm.error != null && model == null
            ? ErrorView(vm.error!, onRetry: vm.load)
            : model == null
            ? const SizedBox.shrink()
            : ListView(
                padding: RepairStepPage.sides(context).copyWith(
                  top: AppSell.pageTop,
                  bottom:
                      AppSell.pageFoot + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  SellVariantHeader(
                    model: model,
                    onChange: () => Navigator.maybePop(context),
                  ),
                  if (variants.isNotEmpty) ...[
                    const SizedBox(height: AppSell.sectionTop),
                    Semantics(
                      header: true,
                      child: Text(
                        'Storage',
                        style: AppSell.section(context.text),
                      ),
                    ),
                    if (_isApple(model)) const _Help(),
                    const SizedBox(height: AppSell.sectionGap),
                  ],
                  for (final (i, variant) in variants.indexed)
                    SellVariantTile(
                      variant: variant,
                      selected: variant == chosen,
                      onTap: () {
                        AppHaptics.tap();
                        setState(() => _chosen = i);
                      },
                    ),
                ],
              ),
      );
    },
  );
}

/// Where to find it, right under the question: a seller who does not know their
/// storage is looking here now.
class _Help extends StatelessWidget {
  const _Help();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSell.helpTop),
    child: Row(
      children: [
        AppIcon(
          AppGlyph.info,
          size: AppSell.helpIcon,
          color: context.market.quiet,
        ),
        const SizedBox(width: AppSell.helpGap),
        Flexible(
          child: Text(
            'Settings \u203a General \u203a About',
            style: AppSell.help(context.text),
          ),
        ),
      ],
    ),
  );
}
