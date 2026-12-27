import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_pressable.dart';
import '../../../ui/components/fit_labels.dart';
import '../../shell/widgets/sky_sheet_page.dart';

/// What a buyer often writes, in one tap: "Still available?" and two offers.
class ChatQuickReplies extends StatelessWidget {
  final num askingPrice;

  /// A message is being sent.
  final bool disabled;
  final ValueChanged<String> onTap;

  const ChatQuickReplies({
    super.key,
    required this.askingPrice,
    required this.disabled,
    required this.onTap,
  });

  static double heightOf(BuildContext context) => math.max(
    AppSize.minTap,
    AppMarket.line(
          AppChat.quickWords(context.text),
          MediaQuery.textScalerOf(context),
        ) +
        AppChat.quickPad * 2,
  );

  /// What is on each, and what it sends.
  List<(String, String)> get _replies {
    final offer5 = ((askingPrice * 0.95) / 100).round() * 100;
    final offer10 = ((askingPrice * 0.90) / 100).round() * 100;
    return [
      ('Still available?', 'Hi, is this phone still available?'),
      if (offer5 > 0)
        ('Offer ${inr(offer5)}', 'Hi, would you consider ${inr(offer5)}?'),
      if (offer10 > 0 && offer10 != offer5)
        ('Offer ${inr(offer10)}', 'Hi, would you consider ${inr(offer10)}?'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final sides = SkySheetPage.sides(context);
    final style = AppChat.quickWords(context.text);
    final scaler = MediaQuery.textScalerOf(context);
    final replies = _replies;

    return LayoutBuilder(
      builder: (context, box) {
        final words = [
          for (final (label, _) in replies)
            labelWidth(context, label, style, scaler).ceilToDouble(),
        ];
        final free =
            box.maxWidth -
            sides.horizontal -
            AppChat.quickGap * (replies.length - 1) -
            words.fold(0.0, (sum, width) => sum + width);
        // Together they fill the row, each with as much round its words.
        final side = free / replies.length / 2;
        final fits = side >= AppChat.quickSide;

        final row = Row(
          children: [
            for (final (i, (label, sends)) in replies.indexed) ...[
              if (i > 0) const SizedBox(width: AppChat.quickGap),
              _chip(
                context,
                label,
                sends,
                words[i] + (fits ? side : AppChat.quickSideWide) * 2,
              ),
            ],
          ],
        );
        return fits
            ? Padding(padding: sides, child: row)
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: sides,
                child: row,
              );
      },
    );
  }

  Widget _chip(
    BuildContext context,
    String label,
    String sends,
    double width,
  ) => AppPressable(
    onTap: disabled ? null : () => onTap(sends),
    semanticLabel: label,
    child: Center(
      widthFactor: 1,
      heightFactor: 1,
      child: Container(
        width: width,
        constraints: const BoxConstraints(minHeight: AppChat.quick),
        padding: const EdgeInsets.symmetric(vertical: AppChat.quickPad),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppChat.pale(context.colors),
          borderRadius: AppChat.quickR,
        ),
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: AppChat.quickWords(context.text),
        ),
      ),
    ),
  );
}
