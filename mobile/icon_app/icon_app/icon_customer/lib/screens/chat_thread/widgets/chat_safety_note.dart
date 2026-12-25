import 'package:flutter/material.dart';

import '../../../core/colors/legacy_colors.dart';

/// Reminder rendered at the bottom of a chat thread warning against advance payments.
class ChatSafetyNote extends StatelessWidget {
  const ChatSafetyNote({super.key});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 10),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: LegacyColors.surfaceDeep,
      borderRadius: BorderRadius.circular(14),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.shield_outlined, size: 16, color: LegacyColors.success),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'Keep the conversation here. Never send an advance payment, an OTP or your UPI PIN '
            'to anyone, however convincing the reason.',
            style: TextStyle(
              fontSize: 11.5,
              height: 1.45,
              color: LegacyColors.textSecondary,
            ),
          ),
        ),
      ],
    ),
  );
}
