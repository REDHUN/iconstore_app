import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../core/colors/legacy_colors.dart';
import '../../core/format.dart';
import '../../state/market_state.dart';
import '../login/login_screen.dart';
import 'chat_thread_view_model.dart';
import 'widgets/chat_composer.dart';
import 'widgets/chat_listing_strip.dart';
import 'widgets/chat_message_bubble.dart';
import 'widgets/chat_safety_note.dart';
import '../../theme/app_spacing.dart';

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

  Future<void> _sendQuick(BuildContext context, String text) async {
    final err = await context.read<ChatThreadViewModel>().sendQuickText(text);
    if (err != null && context.mounted) {
      showMessage(context, err);
    }
  }

  Future<void> _openCustomOffer(BuildContext context, num askingPrice) async {
    final amount = await showDialog<int>(
      context: context,
      builder: (_) => _CustomOfferDialog(askingPrice: askingPrice),
    );
    if (amount == null || !context.mounted) return;
    await _sendQuick(
      context,
      'Hi, would you consider ${inr(amount)} for this phone?',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ChatThreadViewModel>(
      builder: (context, vm, _) {
        final listing = vm.listing;
        final messages = vm.messages;
        return Scaffold(
          backgroundColor: LegacyColors.background,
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
                                color: LegacyColors.textSecondary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                vm.role == 'seller'
                                    ? 'Say hello and answer the buyer’s questions.'
                                    : 'Ask whether the phone is still available, or request more photos.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: LegacyColors.textSecondary,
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
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          4,
                          AppSpacing.page,
                          16,
                        ),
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
                            color: LegacyColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (vm.role == 'buyer' &&
                              listing != null &&
                              listing['state'] == 'active' &&
                              listing['price'] is num)
                            _QuickOfferBar(
                              askingPrice: listing['price'] as num,
                              disabled: vm.sending,
                              onQuickTap: (text) => _sendQuick(context, text),
                              onCustomOffer: () => _openCustomOffer(
                                context,
                                listing['price'] as num,
                              ),
                            ),
                          ChatComposer(
                            controller: vm.inputController,
                            sending: vm.sending,
                            onSend: () => _send(context),
                          ),
                        ],
                      ),
            ],
          ),
        );
      },
    );
  }
}

class _QuickOfferBar extends StatelessWidget {
  final num askingPrice;
  final bool disabled;
  final ValueChanged<String> onQuickTap;
  final VoidCallback onCustomOffer;

  const _QuickOfferBar({
    required this.askingPrice,
    required this.disabled,
    required this.onQuickTap,
    required this.onCustomOffer,
  });

  @override
  Widget build(BuildContext context) {
    final offer5 = ((askingPrice * 0.95) / 100).round() * 100;
    final offer10 = ((askingPrice * 0.90) / 100).round() * 100;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      decoration: const BoxDecoration(
        color: LegacyColors.background,
        border: Border(top: BorderSide(color: LegacyColors.divider)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _OfferChip(
              label: 'Still available?',
              onTap: disabled
                  ? null
                  : () => onQuickTap('Hi, is this phone still available?'),
            ),
            if (offer5 > 0) ...[
              const SizedBox(width: 8),
              _OfferChip(
                label: 'Offer ${inr(offer5)}',
                highlight: true,
                onTap: disabled
                    ? null
                    : () =>
                          onQuickTap('Hi, would you consider ${inr(offer5)}?'),
              ),
            ],
            if (offer10 > 0 && offer10 != offer5) ...[
              const SizedBox(width: 8),
              _OfferChip(
                label: 'Offer ${inr(offer10)}',
                highlight: true,
                onTap: disabled
                    ? null
                    : () =>
                          onQuickTap('Hi, would you consider ${inr(offer10)}?'),
              ),
            ],
            const SizedBox(width: 8),
            _OfferChip(
              label: 'Make an offer',
              onTap: disabled ? null : onCustomOffer,
            ),
          ],
        ),
      ),
    );
  }
}

class _OfferChip extends StatelessWidget {
  final String label;
  final bool highlight;
  final VoidCallback? onTap;

  const _OfferChip({required this.label, this.highlight = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: highlight ? LegacyColors.primarySoft : LegacyColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(99),
        side: BorderSide(
          color: highlight
              ? LegacyColors.primary.withValues(alpha: 0.25)
              : LegacyColors.border,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: highlight
                  ? LegacyColors.primary
                  : LegacyColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomOfferDialog extends StatefulWidget {
  final num askingPrice;

  const _CustomOfferDialog({required this.askingPrice});

  @override
  State<_CustomOfferDialog> createState() => _CustomOfferDialogState();
}

class _CustomOfferDialogState extends State<_CustomOfferDialog> {
  late final TextEditingController _ctrl = TextEditingController(
    text: '${(widget.askingPrice * 0.9).round()}',
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Make an offer'),
      content: TextField(
        controller: _ctrl,
        keyboardType: TextInputType.number,
        autofocus: true,
        decoration: const InputDecoration(
          prefixText: '₹ ',
          labelText: 'Your offer amount',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final v = int.tryParse(_ctrl.text.trim());
            if (v != null && v > 0) Navigator.pop(context, v);
          },
          child: const Text('Send offer'),
        ),
      ],
    );
  }
}
