import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../shell/widgets/sky_sheet_page.dart';
import 'chat_message_bubble.dart';
import 'chat_safety_note.dart';

/// The messages, turned round: the list starts at its foot with the newest one,
/// so a short chat stands right above the message box, and what comes at the top
/// or changes its height there moves nothing.
class ChatMessages extends StatefulWidget {
  final List<dynamic> messages;
  final String otherName;

  /// While there are no messages.
  final String emptyWords;
  final ScrollController controller;

  /// There is no room over the list for the safety note, so it is the first
  /// thing in it.
  final bool withNote;

  const ChatMessages({
    super.key,
    required this.messages,
    required this.otherName,
    required this.emptyWords,
    required this.controller,
    required this.withNote,
  });

  @override
  State<ChatMessages> createState() => _ChatMessagesState();
}

class _ChatMessagesState extends State<ChatMessages> {
  /// Which messages have their time under them.
  List<bool> _timed = const [];

  /// From here on the messages came with the last answer of the server.
  late int _freshFrom = widget.messages.length;

  Map<String, dynamic> _at(int i) =>
      Map<String, dynamic>.from(widget.messages[i] as Map);

  @override
  void didUpdateWidget(ChatMessages old) {
    super.didUpdateWidget(old);
    // Also built again while somebody types; that is no answer of the server.
    if (!identical(old.messages, widget.messages)) {
      _freshFrom = old.messages.length;
    }
  }

  /// Messages in a row of one person and one time have it once, under the last.
  ///
  /// As time passes, two that had the same one may not have it any more. That
  /// would move the page under somebody who reads further up, so there it waits.
  void _setTimes() {
    final n = widget.messages.length;
    final reading =
        widget.controller.hasClients && widget.controller.offset > 1;
    if (reading && _timed.length == n) return;
    _timed = [
      for (var i = 0; i < n; i++)
        i == n - 1 ||
            ChatMessageBubble.isMine(_at(i)) !=
                ChatMessageBubble.isMine(_at(i + 1)) ||
            ChatMessageBubble.timeOf(_at(i)) !=
                ChatMessageBubble.timeOf(_at(i + 1)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final sides = SkySheetPage.sides(context);
    final n = widget.messages.length;
    if (n == 0) return _empty(context, sides);
    _setTimes();
    return ListView.builder(
      controller: widget.controller,
      reverse: true,
      padding: sides.copyWith(top: AppChat.listTop, bottom: AppChat.listFoot),
      itemCount: n + (widget.withNote ? 1 : 0),
      itemBuilder: (context, i) {
        if (i == n) {
          return const Padding(
            padding: EdgeInsets.only(bottom: AppChat.listTop),
            child: ChatSafetyNote(),
          );
        }
        final at = n - 1 - i;
        final message = _at(at);
        return Padding(
          padding: EdgeInsets.only(bottom: i == 0 ? 0 : AppChat.gap),
          child: ChatMessageBubble(
            message: message,
            otherName: widget.otherName,
            showTime: _timed[at],
            fresh: at >= _freshFrom && !ChatMessageBubble.isMine(message),
          ),
        );
      },
    );
  }

  Widget _empty(BuildContext context, EdgeInsets sides) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      padding: sides,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: AppChat.emptyPad),
            if (widget.withNote) ...[
              const ChatSafetyNote(),
              const SizedBox(height: AppChat.listTop),
            ],
            Container(
              width: AppChat.emptyCircle,
              height: AppChat.emptyCircle,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppChat.pale(context.colors),
                shape: BoxShape.circle,
              ),
              child: AppIcon(
                AppGlyph.message,
                size: AppChat.emptyIcon,
                color: AppSeller.mark(context.colors),
              ),
            ),
            const SizedBox(height: AppChat.emptyGap),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppChat.emptyWords),
              child: Text(
                widget.emptyWords,
                textAlign: TextAlign.center,
                style: AppChat.empty(context.text),
              ),
            ),
            const SizedBox(height: AppChat.emptyPad),
          ],
        ),
      ),
    ),
  );
}
