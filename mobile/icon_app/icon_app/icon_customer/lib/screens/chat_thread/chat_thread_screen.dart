import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../core/colors/app_colors.dart';
import '../../state/market_state.dart';
import '../login/login_screen.dart';
import 'chat_thread_view_model.dart';
import 'widgets/chat_composer.dart';
import 'widgets/chat_listing_strip.dart';
import 'widgets/chat_message_bubble.dart';
import 'widgets/chat_safety_note.dart';

/// Opens the chat with the seller of [listing], asking to log in first.
Future<void> openChatForListing(
  BuildContext context,
  Map<String, dynamic> listing,
) async {
  if (!await ensureLoggedIn(context) || !context.mounted) return;
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) =>
          ChatThreadScreen(listingId: listing['id'] as int, listing: listing),
    ),
  );
}

class ChatThreadScreen extends StatelessWidget {
  final int? threadId;
  final int? listingId;
  final Map<String, dynamic>? listing;

  const ChatThreadScreen({
    super.key,
    this.threadId,
    this.listingId,
    this.listing,
  }) : assert(threadId != null || listingId != null);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => ChatThreadViewModel(
        marketState: c.read<MarketState>(),
        initialThreadId: threadId,
        listingId: listingId,
        initialListing: listing,
      )..start(),
      child: const _ChatThreadView(),
    );
  }
}

class _ChatThreadView extends StatelessWidget {
  const _ChatThreadView();

  Future<void> _send(BuildContext context) async {
    final err = await context.read<ChatThreadViewModel>().sendMessage();
    if (err != null && context.mounted) {
      showMessage(context, err);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ChatThreadViewModel>(
      builder: (context, vm, _) {
        final listing = vm.listing;
        final messages = vm.messages;
        return Scaffold(
          backgroundColor: AppColors.background,
          body: Column(
            children: [
              PageHeader(
                vm.headerTitle,
                back: true,
                subtitle: listing == null ? null : '${listing['title']}',
              ),
              if (listing != null) ChatListingStrip(listing: listing),
              Expanded(
                child: vm.thread == null
                    ? (vm.error == null
                          ? const ShimmerList()
                          : Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  '${vm.error}',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ))
                    : messages.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 36),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.chat_bubble_outline,
                                size: 34,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                vm.role == 'seller'
                                    ? 'Say hello and answer the buyer’s questions.'
                                    : 'Ask whether the phone is still available, or request more photos.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13.5,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: vm.scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        itemCount: messages.length + 1,
                        itemBuilder: (_, i) {
                          if (i == messages.length) {
                            return const ChatSafetyNote();
                          }
                          return ChatMessageBubble(
                            message: Map<String, dynamic>.from(
                              messages[i] as Map,
                            ),
                          );
                        },
                      ),
              ),
              if (vm.thread != null)
                vm.isClosed
                    ? const BottomAction(
                        child: Text(
                          'iCON closed this chat.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      )
                    : ChatComposer(
                        controller: vm.inputController,
                        sending: vm.sending,
                        onSend: () => _send(context),
                      ),
            ],
          ),
        );
      },
    );
  }
}
