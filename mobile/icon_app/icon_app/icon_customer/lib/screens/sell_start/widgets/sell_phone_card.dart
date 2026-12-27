import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_pressable.dart';
import '../../../ui/components/fit_labels.dart';
import '../../repair_landing/widgets/repair_card.dart';
import '../../repair_landing/widgets/repair_phone_photo.dart';

/// "₹67,000", or nothing: a phone nobody has priced yet is not worth nought.
String? upToPrice(Map<String, dynamic> model) {
  final price = model['max_buyback_price'];
  return price is num && price > 0 ? inr(price) : null;
}

/// What phones side by side have the same: how many lines a name gets, and with
/// it how high they all are.
class SellPhoneRow {
  final double width;
  final int lines;
  final double height;

  const SellPhoneRow._(this.width, this.lines, this.height);

  factory SellPhoneRow.of(
    BuildContext context, {
    required Iterable<String> names,
    required double width,
  }) {
    final text = context.text;
    final scaler = MediaQuery.textScalerOf(context);
    final style = AppSell.phoneName(text);
    final room = width - AppSell.phoneSide * 2;
    final lines = names.fold(
      1,
      (most, name) => math.max(
        most,
        linesOf(context, name, style, width: room, max: AppSell.phoneLines),
      ),
    );
    return SellPhoneRow._(
      width,
      lines,
      (AppSell.phoneTop +
              AppSell.phonePhoto +
              AppSell.phoneNameTop +
              AppMarket.line(style, scaler) * lines +
              AppMarket.line(AppSell.upTo(text), scaler) +
              AppSell.phoneFoot)
          .ceilToDouble(),
    );
  }
}

/// A phone to choose, with the most that can be paid for it.
class SellPhoneCard extends StatelessWidget {
  final Map<String, dynamic> model;
  final String name;
  final SellPhoneRow row;
  final ValueChanged<Map<String, dynamic>> onTap;

  const SellPhoneCard({
    super.key,
    required this.model,
    required this.name,
    required this.row,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final up = upToPrice(model);
    final style = AppSell.phoneName(text);
    final room = row.width - AppSell.phoneSide * 2;
    final shown = fitWhole(
      context,
      name,
      style,
      width: room,
      lines: row.lines,
      least: AppSell.phoneLeast,
    );
    return Semantics(
      container: true,
      child: SizedBox(
        width: row.width,
        height: row.height,
        child: AppPressable(
          onTap: () => onTap(model),
          semanticLabel: up == null ? name : '$name, get up to $up',
          child: RepairCard(
            radius: AppSell.phoneR,
            padding: const EdgeInsets.fromLTRB(
              AppSell.phoneSide,
              AppSell.phoneTop,
              AppSell.phoneSide,
              0,
            ),
            child: Column(
              children: [
                SizedBox(
                  height: AppSell.phonePhoto,
                  child: RepairPhonePhoto(model['image']?.toString()),
                ),
                const SizedBox(height: AppSell.phoneNameTop),
                SizedBox(
                  // Lines of about the same length: "Apple" over "iPhone 16e".
                  width: evenWidth(
                    context,
                    shown.words,
                    style,
                    width: room,
                    scaler: shown.scaler,
                  ).ceilToDouble().clamp(0, room),
                  child: Text(
                    shown.words,
                    textAlign: TextAlign.center,
                    maxLines: row.lines,
                    textScaler: shown.scaler,
                    style: style,
                  ),
                ),
                if (up != null)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.topCenter,
                      child: Text.rich(
                        TextSpan(
                          text: 'Get up to ',
                          children: [
                            TextSpan(
                              text: up,
                              style: AppSell.upToPrice(
                                text,
                                context.colors.success,
                              ),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        style: AppSell.upTo(text),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
