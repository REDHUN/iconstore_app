import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';
import '../../../ui/components/drawing.dart';
import '../../../ui/components/fit_labels.dart';

/// The message box, with the send button in it.
class ChatComposer extends StatelessWidget {
  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  /// How far it may grow: less where a longer one would cover the messages.
  final int lines;

  const ChatComposer({
    super.key,
    required this.controller,
    required this.sending,
    required this.onSend,
    this.lines = AppChat.boxLines,
  });

  static const _hint = 'Write a message';

  static double _room(double width) =>
      width - AppChat.boxLeft - AppChat.sendRoom - AppChat.cursor;

  /// How many lines [words] take in a box of [width].
  static int linesIn(BuildContext context, String words, double width) =>
      math.max(
        1,
        linesOf(
          context,
          words,
          AppChat.typed(context.text),
          width: math.max(0, _room(width)),
          max: AppChat.boxLines,
        ),
      );

  /// How high the box is with [lines] lines.
  static double heightOf(BuildContext context, int lines) => math.max(
    AppChat.box,
    AppMarket.line(
              AppChat.typed(context.text),
              MediaQuery.textScalerOf(context),
            ) *
            lines +
        AppChat.boxPad * 2,
  );

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return Container(
      constraints: const BoxConstraints(minHeight: AppChat.box),
      decoration: softCard(context, AppChat.boxR),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const SizedBox(width: AppChat.boxLeft),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final style = AppChat.hint(text);
                final scaler = MediaQuery.textScalerOf(context);
                final fit = fitLabels(
                  context,
                  labels: const [_hint],
                  style: style,
                  room: box.maxWidth - AppChat.cursor,
                );
                final size = style.fontSize!;
                return TextField(
                  controller: controller,
                  minLines: 1,
                  maxLines: lines,
                  maxLength: 2000,
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: (_) => onSend(),
                  style: AppChat.typed(text),
                  cursorColor: context.market.mark,
                  decoration: InputDecoration(
                    hintText: _hint,
                    // Whole on its one line, also in large text.
                    hintStyle: style.copyWith(
                      fontSize: size * fit.scale(size) / scaler.scale(size),
                    ),
                    hintMaxLines: 1,
                    counterText: '',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: AppChat.boxPad,
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(
              right: AppChat.sendOut,
              bottom: AppChat.sendOut,
            ),
            child: ValueListenableBuilder(
              valueListenable: controller,
              builder: (context, typed, _) =>
                  _send(context, ready: typed.text.trim().isNotEmpty),
            ),
          ),
        ],
      ),
    );
  }

  Widget _send(BuildContext context, {required bool ready}) {
    final market = context.market;
    final on = ready || sending;
    return AppPressable(
      onTap: ready && !sending ? onSend : null,
      semanticLabel: 'Send',
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: AnimatedContainer(
          duration: AppMotion.of(context, AppMotion.press),
          width: AppChat.send,
          height: AppChat.send,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? market.fill : AppChat.pale(context.colors),
            shape: BoxShape.circle,
          ),
          child: sending
              ? SizedBox.square(
                  dimension: AppChat.sendWait,
                  child: CircularProgressIndicator(
                    strokeWidth: AppChat.sendWaitLine,
                    color: market.onFill,
                  ),
                )
              : AppIcon(
                  AppGlyph.send,
                  size: AppChat.sendIcon,
                  color: on ? market.onFill : market.quiet,
                ),
        ),
      ),
    );
  }
}
