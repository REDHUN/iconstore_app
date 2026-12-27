import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../common/widgets/person.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/fit_labels.dart';
import '../../shell/widgets/sky_sheet_page.dart';

/// Who the other person is, on the sky beside Back: the first letter, the name
/// and "Seller" or "Buyer".
class ChatPerson extends StatelessWidget {
  final String name;
  final String role;
  final SkyInk ink;

  const ChatPerson({
    super.key,
    required this.name,
    required this.role,
    required this.ink,
  });

  /// How high the name and the role are together at [scaler].
  static double heightOf(AppTextStyles text, TextScaler scaler, Color on) =>
      math.max(
        AppChat.avatar,
        AppMarket.line(AppChat.person(text, on), scaler) +
            AppMarket.line(AppChat.role(text, on), scaler),
      );

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final style = AppChat.person(text, ink.words);
    return Row(
      children: [
        InitialDisc(
          name: name.trim(),
          size: AppChat.avatar,
          icon: AppChat.avatarIcon,
          letter: AppChat.letter,
          // The main colour cannot be seen on a dark sky.
          onDark: !ink.light,
        ),
        const SizedBox(width: AppChat.personGap),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, box) {
                  final shown = fitWhole(
                    context,
                    name,
                    style,
                    width: box.maxWidth,
                    lines: 1,
                    least: AppChat.nameLeast,
                  );
                  return Semantics(
                    header: true,
                    label: name,
                    excludeSemantics: true,
                    child: Text(
                      shown.words,
                      maxLines: 1,
                      textScaler: shown.scaler,
                      style: style,
                    ),
                  );
                },
              ),
              Text(
                role,
                maxLines: 1,
                style: AppChat.role(
                  text,
                  ink.words.withValues(alpha: AppRepair.stepQuiet),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
