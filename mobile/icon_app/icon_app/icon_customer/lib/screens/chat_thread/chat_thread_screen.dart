import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/open_pages.dart';
import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../core/format.dart';
import '../../state/market_state.dart';
import '../../theme/theme.dart';
import '../login/login_screen.dart';
import '../shell/widgets/sky_sheet_page.dart';
import 'chat_thread_view_model.dart';
import 'widgets/chat_ad_card.dart';
import 'widgets/chat_composer.dart';
import 'widgets/chat_messages.dart';
import 'widgets/chat_offer_sheet.dart';
import 'widgets/chat_person.dart';
import 'widgets/chat_quick_replies.dart';
import 'widgets/chat_room.dart';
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
      child: LivePage(
        model: NewsModel.chat,
        id: (context) => context.read<ChatThreadViewModel>().threadId,
        refresh: (context) => context.read<ChatThreadViewModel>().refresh(),
        child: const _ChatThreadView(),
      ),
    );
  }
}

class _ChatThreadView extends StatefulWidget {
  const _ChatThreadView();

  @override
  State<_ChatThreadView> createState() => _ChatThreadViewState();
}

class _ChatThreadViewState extends State<_ChatThreadView> {
  late final _input = context.read<ChatThreadViewModel>().inputController;

  /// How many lines the message in the box takes. With one more there may be no
  /// room for something else on the page.
  int _typed = 1;

  @override
  void initState() {
    super.initState();
    _input.addListener(_onTyped);
  }

  @override
  void dispose() {
    _input.removeListener(_onTyped);
    super.dispose();
  }

  double get _width =>
      MediaQuery.sizeOf(context).width - SkySheetPage.sides(context).horizontal;

  void _onTyped() {
    if (ChatComposer.linesIn(context, _input.text, _width) != _typed) {
      setState(() {});
    }
  }

  Future<void> _send() async {
    final err = await context.read<ChatThreadViewModel>().sendMessage();
    if (err != null && mounted) showMessage(context, err);
  }

  Future<void> _sendQuick(String text) async {
    final err = await context.read<ChatThreadViewModel>().sendQuickText(text);
    if (err != null && mounted) showMessage(context, err);
  }

  Future<void> _makeOffer(Map<String, dynamic> listing) async {
    final amount = await askForOffer(context, listing);
    if (amount == null || !mounted) return;
    await _sendQuick('Hi, would you consider ${inr(amount)} for this phone?');
  }

  ChatRoom _roomFor({
    required Map<String, dynamic>? listing,
    required bool open,
    required bool offers,
    required bool note,
  }) {
    final media = MediaQuery.of(context);
    final text = context.text;
    final onSky = AppChat.onSky(media.textScaler);
    _typed = ChatComposer.linesIn(context, _input.text, _width);
    return ChatRoom.within(
      media.size.height - media.viewInsets.bottom,
      fixed:
          media.padding.top +
          AppChat.top(ChatPerson.heightOf(text, onSky, AppMarket.ink(text))) +
          AppChat.boxUp +
          AppChat.boxFoot +
          media.padding.bottom,
      card: listing == null
          ? 0
          : AppChat.adTop +
                ChatAdCard.heightOf(
                  context,
                  listing,
                  width: _width,
                  scaler: onSky,
                  offers: offers,
                ),
      quick: offers
          ? ChatQuickReplies.heightOf(context) + AppChat.quickFoot
          : 0,
      note: note
          ? AppChat.noteTop + ChatSafetyNote.heightOf(context, _width)
          : 0,
      typed: open ? _typed : 1,
      box: (lines) => ChatComposer.heightOf(context, lines),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ChatThreadViewModel>();
    final listing = vm.listing;
    final loaded = vm.thread != null;
    final open = loaded && !vm.isClosed;
    final price = listing?['price'];
    final offers =
        open &&
        vm.role == 'buyer' &&
        listing?['state'] == 'active' &&
        price is num;
    // A chat that could not be opened has nothing to warn about.
    final note = loaded || vm.error == null;
    final room = _roomFor(
      listing: listing,
      open: open,
      offers: offers,
      note: note,
    );
    final sides = SkySheetPage.sides(context);

    return SkySheetPage(
      title: (context, ink) => loaded
          ? ChatPerson(
              name: vm.headerTitle,
              role: vm.role == 'seller' ? 'Buyer' : 'Seller',
              ink: ink,
            )
          : SkyTitle(vm.headerTitle, ink: ink),
      below: listing == null || !room.card
          ? null
          : (context, _) => Padding(
              padding: AppSpacing.pageH.copyWith(top: AppChat.adTop),
              child: ChatAdCard(
                listing: listing,
                offers: offers,
                onOffer: vm.sending ? null : () => _makeOffer(listing),
              ),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (note && room.note)
            Padding(
              padding: sides.copyWith(top: AppChat.noteTop),
              child: const ChatSafetyNote(),
            ),
          // They keep their place and their words when a part goes or comes.
          Expanded(
            key: const ValueKey('messages'),
            child: loaded
                ? ChatMessages(
                    messages: vm.messages,
                    otherName: vm.headerTitle,
                    emptyWords: vm.role == 'seller'
                        ? 'Say hello and answer the buyer’s questions.'
                        : 'Ask whether the phone is still available, or '
                              'request more photos.',
                    controller: vm.scrollController,
                    withNote: !room.note,
                  )
                : vm.error == null
                ? const ShimmerList()
                : Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.s24),
                      child: Text(
                        '${vm.error}',
                        textAlign: TextAlign.center,
                        style: AppChat.empty(context.text),
                      ),
                    ),
                  ),
          ),
          if (offers && room.quick)
            Padding(
              padding: const EdgeInsets.only(bottom: AppChat.quickFoot),
              child: ChatQuickReplies(
                askingPrice: price,
                disabled: vm.sending,
                onTap: _sendQuick,
              ),
            ),
          if (open)
            Padding(
              key: const ValueKey('box'),
              padding: sides.copyWith(
                top: AppChat.boxUp,
                bottom: AppChat.boxFoot + MediaQuery.paddingOf(context).bottom,
              ),
              child: ChatComposer(
                controller: vm.inputController,
                sending: vm.sending,
                onSend: _send,
                lines: room.lines,
              ),
            )
          else if (loaded)
            SafeArea(
              top: false,
              child: Padding(
                padding: AppChat.closedPad,
                child: Text(
                  'iCON closed this chat.',
                  textAlign: TextAlign.center,
                  style: AppChat.closed(context.text),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
