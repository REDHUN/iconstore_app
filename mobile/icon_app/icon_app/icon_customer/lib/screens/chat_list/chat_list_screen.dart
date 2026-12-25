import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/animations/animated_empty_state.dart';
import '../../common/widgets/common.dart';
import '../../core/design.dart';
import '../../common/widgets/shimmer.dart';
import '../../state/auth_state.dart';
import '../../state/market_state.dart';
import '../chat_thread/chat_thread_screen.dart';
import '../login/login_screen.dart';
import 'chat_list_view_model.dart';
import 'widgets/chat_thread_tile.dart';
import '../../theme/app_spacing.dart';

/// Conversations about ads.
///
/// A header action in the one-bar layout, a tab of the market's own bar in
/// the classic one. See [embedded] on [SavedListingsScreen] for why that
/// distinction decides whether this brings its own Scaffold.
class ChatListScreen extends StatelessWidget {
  final bool embedded;

  const ChatListScreen({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => ChatListViewModel(
        authState: c.read<AuthState>(),
        marketState: c.read<MarketState>(),
      )..start(),
      child: _ChatListView(embedded: embedded),
    );
  }
}

class _ChatListView extends StatelessWidget {
  final bool embedded;

  const _ChatListView({required this.embedded});

  @override
  Widget build(BuildContext context) {
    return Consumer<ChatListViewModel>(
      builder: (context, vm, _) {
        final items = vm.items;
        final body = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              'Chats',
              back: !embedded,
              subtitle: 'Your conversations about phones',
            ),
            Expanded(
              child: !vm.loggedIn
                  ? AnimatedEmptyState(
                      kind: EmptyStateKind.messages,
                      title: 'Log in to see your chats',
                      message:
                          'Message sellers about their ads, and answer buyers asking about yours.',
                      actionLabel: 'Log in',
                      onAction: () async {
                        if (await ensureLoggedIn(context)) vm.load();
                      },
                    )
                  : vm.error != null && items == null
                  ? AnimatedEmptyState(
                      kind: EmptyStateKind.serverError,
                      message: '${vm.error}',
                      onAction: vm.load,
                    )
                  : items == null
                  ? const ShimmerList()
                  : items.isEmpty
                  ? const AnimatedEmptyState(
                      kind: EmptyStateKind.messages,
                      title: 'No chats yet',
                      message:
                          'Tap "Chat" on any ad to ask the seller a question. '
                          'Messages about your own ads show up here too.',
                    )
                  : RefreshIndicator(
                      onRefresh: vm.load,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          8,
                          AppSpacing.page,
                          24,
                        ),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final t = Map<String, dynamic>.from(items[i] as Map);
                          final listing = Map<String, dynamic>.from(
                            t['listing'] as Map,
                          );
                          return ChatThreadTile(
                            thread: t,
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ChatThreadScreen(
                                    threadId: t['id'] as int,
                                    listing: listing,
                                  ),
                                ),
                              );
                              vm.load();
                            },
                          );
                        },
                      ),
                    ),
            ),
          ],
        );
        return embedded
            ? body
            : Scaffold(
                backgroundColor: IconDesign.of(context).background,
                body: body,
              );
      },
    );
  }
}
