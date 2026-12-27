import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../theme/theme.dart';

/// Single aligned chat bubble with sender styling and relative timestamp.
class ChatMessageBubble extends StatelessWidget {
  final Map<String, dynamic> message;

  const ChatMessageBubble({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final mine = message['mine'] == true;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.74,
        ),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(13, 9, 13, 7),
        decoration: BoxDecoration(
          color: mine ? context.colors.mainBlock : context.colors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(mine ? 16 : 4),
            bottomRight: Radius.circular(mine ? 4 : 16),
          ),
          border: mine
              ? null
              : Border.all(color: context.colors.borderHairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${message['body']}',
              style: TextStyle(
                fontSize: 14.5,
                height: 1.4,
                color: mine
                    ? context.colors.textOnInverse
                    : context.colors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              timeAgo(message['sent_at'] as String?),
              style: TextStyle(
                fontSize: 10.5,
                color: mine
                    ? context.colors.textOnInverseMuted
                    : context.colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
