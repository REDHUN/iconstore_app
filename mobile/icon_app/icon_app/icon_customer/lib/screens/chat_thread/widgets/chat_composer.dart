import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../theme/theme.dart';

/// Bottom message composer bar with multiline field and send action.
class ChatComposer extends StatelessWidget {
  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  const ChatComposer({
    super.key,
    required this.controller,
    required this.sending,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) => BottomAction(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            minLines: 1,
            maxLines: 4,
            maxLength: 2000,
            textCapitalization: TextCapitalization.sentences,
            onSubmitted: (_) => onSend(),
            decoration: const InputDecoration(
              hintText: 'Write a message',
              counterText: '',
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 13,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: context.colors.actionPrimary,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: sending ? null : onSend,
            child: SizedBox(
              width: 50,
              height: 50,
              child: sending
                  ? Padding(
                      padding: const EdgeInsets.all(15),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: context.colors.markOn(
                          context.colors.actionPrimary,
                        ),
                      ),
                    )
                  : Icon(
                      Icons.send_rounded,
                      color: context.colors.markOn(
                        context.colors.actionPrimary,
                      ),
                      size: 20,
                    ),
            ),
          ),
        ),
      ],
    ),
  );
}
