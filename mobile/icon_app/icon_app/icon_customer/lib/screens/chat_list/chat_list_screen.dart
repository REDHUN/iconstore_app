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

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => ChatListViewModel(
        authState: c.read<AuthState>(),
        marketState: c.read<MarketState>(),
      )..start(),
      child: const _ChatListView(),
    );
  }
}

class _ChatListView extends StatelessWidget {
  const _ChatListView();

  @override
  Widget build(BuildContext context) {
    return Consumer<ChatListViewModel>(
      builder: (context, vm, _) {
        final items = vm.items;
        // Its own Scaffold: this was a tab inside [MarketScreen]'s and is a
        // pushed route now, so without one it draws with no Material ancestor.
        return Scaffold(
          backgroundColor: IconDesign.of(context).background,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageHeader(
                'Chats',
                back: true,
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
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final t = Map<String, dynamic>.from(
                              items[i] as Map,
                            );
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
          ),
        );
      },
    );
  }
}
