import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';

/// Warns against advance payments, over the messages of every chat.
class ChatSafetyNote extends StatelessWidget {
  const ChatSafetyNote({super.key});

  static TextSpan _words(AppTextStyles text) => TextSpan(
    style: AppChat.note(text),
    children: [
      const TextSpan(text: 'Keep the conversation here. '),
      TextSpan(
        text: 'Never send an advance payment, an OTP or your UPI PIN',
        style: AppChat.noteStrong(text),
      ),
      const TextSpan(text: ' to anyone, however convincing the reason.'),
    ],
  );

  /// How high it is in [width].
  static double heightOf(BuildContext context, double width) {
    final painter =
        TextPainter(
          text: _words(context.text),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(
          maxWidth: math.max(
            0,
            width -
                AppChat.notePad.horizontal -
                AppChat.noteIcon -
                AppChat.noteGap,
          ),
        );
    final height = math.max(AppChat.noteIcon, painter.height);
    painter.dispose();
    return AppChat.notePad.vertical + height;
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: AppChat.notePad,
    decoration: BoxDecoration(
      color: AppChat.pale(context.colors),
      borderRadius: AppChat.noteR,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIcon(
          AppGlyph.shield,
          size: AppChat.noteIcon,
          color: context.colors.success,
        ),
        const SizedBox(width: AppChat.noteGap),
        Expanded(child: Text.rich(_words(context.text))),
      ],
    ),
  );
}
