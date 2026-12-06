import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../sell_questions/sell_questions_screen.dart';
import 'sell_variant_view_model.dart';
import 'widgets/sell_variant_header.dart';

class SellVariantScreen extends StatelessWidget {
  final int modelId;

  const SellVariantScreen({super.key, required this.modelId});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SellVariantViewModel(modelId: modelId)..load(),
      child: const _SellVariantView(),
    );
  }
}

class _SellVariantView extends StatelessWidget {
  const _SellVariantView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader(
            'Choose variant',
            eyebrow: 'Step 2 of 4',
            back: true,
            bottom: StepProgress(step: 2),
          ),
          Expanded(
            child: Consumer<SellVariantViewModel>(
              builder: (context, vm, _) {
                if (vm.loading && vm.model == null) {
                  return const SingleChildScrollView(child: ShimmerDetail());
                }
                if (vm.error != null && vm.model == null) {
                  return ErrorView(vm.error!, onRetry: vm.load);
                }
                final model = vm.model!;
                final variants = (model['variants'] as List?) ?? const [];
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: [
                    SellVariantHeader(model: model),
                    const SizedBox(height: 20),
                    const GroupLabel(
                      'RAM / storage  ·  find it in Settings › About phone',
                    ),
                    for (final raw in variants)
                      SellVariantTile(
                        variant: Map<String, dynamic>.from(raw as Map),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SellQuestionsScreen(
                              model: model,
                              variant: Map<String, dynamic>.from(raw),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
