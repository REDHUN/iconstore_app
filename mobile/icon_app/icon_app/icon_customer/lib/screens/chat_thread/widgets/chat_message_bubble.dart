import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../theme/theme.dart';

/// One message: mine at the right, the other person's at the left, and when it
/// was sent under it.
class ChatMessageBubble extends StatelessWidget {
  final Map<String, dynamic> message;

  /// The name of the other person.
  final String otherName;

  /// Off when the next message is of the same person and the same time.
  final bool showTime;

  /// It has just come from the other person: a screen reader reads it by itself.
  final bool fresh;

  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.otherName,
    this.showTime = true,
    this.fresh = false,
  });

  static bool isMine(Map<String, dynamic> message) => message['mine'] == true;
  static String timeOf(Map<String, dynamic> message) =>
      timeAgo(message['sent_at'] as String?);

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final market = context.market;
    final mine = isMine(message);
    final body = '${message['body'] ?? ''}';
    final time = timeOf(message);

    return Semantics(
      container: true,
      liveRegion: fresh,
      excludeSemantics: true,
      label: [
        '${mine ? 'You' : otherName}: $body',
        if (time.isNotEmpty) time,
      ].join(', '),
      child: Column(
        crossAxisAlignment: mine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, box) => Container(
              constraints: BoxConstraints(
                maxWidth: math.min(
                  AppChat.bubble,
                  box.maxWidth * AppChat.bubbleShare,
                ),
              ),
              padding: AppChat.bubblePad,
              decoration: BoxDecoration(
                color: mine ? market.fill : context.colors.surface,
                borderRadius: AppChat.bubbleR(mine: mine),
                boxShadow: mine ? null : market.chipShadow,
              ),
              child: Text(
                body,
                textWidthBasis: TextWidthBasis.longestLine,
                style: AppChat.words(
                  text,
                  mine ? market.onFill : AppMarket.ink(text),
                ),
              ),
            ),
          ),
          if (showTime && time.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppChat.timeSide,
                AppChat.timeTop,
                AppChat.timeSide,
                0,
              ),
              child: Text(time, style: AppChat.time(text)),
            ),
        ],
      ),
    );
  }
}
