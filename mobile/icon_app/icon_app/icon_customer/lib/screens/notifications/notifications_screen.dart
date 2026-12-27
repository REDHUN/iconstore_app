import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_empty_state.dart';
import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../state/auth_state.dart';
import '../login/login_screen.dart';
import '../order_detail/order_detail_screen.dart';
import '../product_details/product_details_screen.dart';
import '../repair_detail/repair_detail_screen.dart';
import '../sell_request_detail/sell_request_detail_screen.dart';
import 'notifications_view_model.dart';
import 'widgets/notification_tile.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.select<AuthState, bool>((a) => a.loggedIn);
    if (!loggedIn) {
      return Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeader('Notifications', back: true),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: FilledButton(
                    onPressed: () => ensureLoggedIn(context),
                    child: const Text('Log in to see updates'),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return ChangeNotifierProvider(
      create: (_) => NotificationsViewModel()..load(),
      child: const _NotificationsView(),
    );
  }
}

class _NotificationsView extends StatelessWidget {
  const _NotificationsView();

  Widget? _targetScreen(Map<String, dynamic> n) {
    final resId = n['res_id'] as int?;
    if (resId == null) return null;
    return switch (n['res_model']) {
      'sale.order' => OrderDetail(id: resId),
      'icon.buyback.order' => SellRequestDetail(id: resId),
      'icon.repair.booking' => RepairDetail(id: resId),
      // "Back in stock": the id is the phone, not the variant.
      'product.template' => ProductScreen(productId: resId),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader('Notifications', back: true),
          Expanded(
            child: Consumer<NotificationsViewModel>(
              builder: (context, vm, _) {
                if (vm.loading && vm.items.isEmpty) {
                  return const ShimmerList(count: 6);
                }
                if (vm.error != null && vm.items.isEmpty) {
                  return ErrorView(vm.error!, onRetry: vm.load);
                }
                if (vm.items.isEmpty) {
                  return AnimatedEmptyState(
                    kind: EmptyStateKind.notifications,
                    actionLabel: 'Back',
                    onAction: () => Navigator.pop(context),
                  );
                }
                return RefreshIndicator(
                  onRefresh: vm.load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    itemCount: vm.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final n = Map<String, dynamic>.from(vm.items[i] as Map);
                      final page = _targetScreen(n);
                      return NotificationTile(
                        notification: n,
                        onTap: page == null
                            ? null
                            : () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => page),
                              ),
                      );
                    },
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
