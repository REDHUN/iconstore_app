import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_empty_state.dart';
import '../../common/widgets/common.dart';
import '../../common/widgets/design/icon_states.dart';
import '../../common/widgets/shimmer.dart';
import 'stores_view_model.dart';
import 'widgets/store_card.dart';

class StoresScreen extends StatelessWidget {
  const StoresScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => StoresViewModel()..load(),
      child: const _StoresView(),
    );
  }
}

class _StoresView extends StatelessWidget {
  const _StoresView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader('iCON stores', back: true),
          Expanded(
            child: Consumer<StoresViewModel>(
              builder: (context, vm, _) {
                if (vm.loading) return const ShimmerList(count: 4);
                if (vm.error != null) {
                  return ErrorView(vm.error!, onRetry: vm.load);
                }
                if (vm.stores.isEmpty) {
                  return IconEmptyState(
                    kind: EmptyStateKind.noNearby,
                    title: 'No iCON stores listed yet',
                    message:
                        'There are no stores to show right now. Please check '
                        'back soon, or reach us from Account > Help.',
                    actionLabel: 'Try again',
                    onAction: vm.load,
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  itemCount: vm.stores.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => StoreCard(
                    store: Map<String, dynamic>.from(vm.stores[i] as Map),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
