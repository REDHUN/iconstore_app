import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/colors/legacy_colors.dart';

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
          color: LegacyColors.primary,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: sending ? null : onSend,
            child: SizedBox(
              width: 50,
              height: 50,
              child: sending
                  ? const Padding(
                      padding: EdgeInsets.all(15),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: LegacyColors.accent,
                      ),
                    )
                  : const Icon(
                      Icons.send_rounded,
                      color: LegacyColors.accent,
                      size: 20,
                    ),
            ),
          ),
        ),
      ],
    ),
  );
}
