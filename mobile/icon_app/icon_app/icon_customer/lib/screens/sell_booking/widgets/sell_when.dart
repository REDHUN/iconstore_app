import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../common/widgets/common.dart' show AppHaptics;
import '../../../core/booking_slots.dart';
import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_pressable.dart';
import '../../../ui/components/fit_labels.dart';

/// Something to choose in a row of its kind: a day, a slot, or how to be paid. Dark
/// when it is chosen, and pale when it cannot be.
class SellPick extends StatelessWidget {
  final bool chosen;
  final bool open;

  /// What a screen reader says.
  final String label;
  final VoidCallback onTap;
  final double height;
  final BorderRadius radius;
  final double side;
  final Widget Function(Color ink) builder;

  const SellPick({
    super.key,
    required this.chosen,
    this.open = true,
    required this.label,
    required this.onTap,
    required this.height,
    required this.radius,
    required this.side,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    void tap() {
      AppHaptics.tap();
      onTap();
    }

    final box = AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.press),
      constraints: BoxConstraints(minHeight: height),
      padding: EdgeInsets.symmetric(horizontal: side),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: chosen ? context.market.fill : context.colors.surface,
        borderRadius: radius,
        boxShadow: open ? context.market.cardShadow : null,
      ),
      child: builder(
        chosen ? context.market.onFill : AppMarket.ink(context.text),
      ),
    );
    return Semantics(
      container: true,
      label: label,
      button: true,
      enabled: open,
      selected: chosen,
      inMutuallyExclusiveGroup: true,
      onTap: open ? tap : null,
      excludeSemantics: true,
      child: open
          ? AppPressable(onTap: tap, child: box)
          : Opacity(opacity: AppSell.closed, child: box),
    );
  }
}

/// The next seven days, in a row that scrolls sideways out of the page.
class SellDays extends StatelessWidget {
  final String? date;
  final DateTime now;
  final ValueChanged<String> onDate;

  /// The margins of the page.
  final EdgeInsets sides;

  const SellDays({
    super.key,
    required this.date,
    required this.now,
    required this.onDate,
    required this.sides,
  });

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final scaler = MediaQuery.textScalerOf(context);
    final ink = AppMarket.ink(text);
    final days = [
      for (final (i, day) in bookingDays(now).indexed)
        (
          name: i == 0 ? 'Today' : DateFormat('EEE').format(day),
          day: DateFormat('d MMM').format(day),
          value: isoDate(day),
        ),
    ];
    // All as wide and as high as each other, also in large text.
    final width = days.fold(
      AppSell.day.width,
      (most, d) => math.max(
        most,
        AppSell.daySide * 2 +
            math
                .max(
                  labelWidth(
                    context,
                    d.name,
                    AppSell.dayName(text, ink),
                    scaler,
                  ),
                  labelWidth(
                    context,
                    d.day,
                    AppSell.dayDate(text, ink),
                    scaler,
                  ),
                )
                .ceil(),
      ),
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: sides,
      child: Row(
        spacing: AppSell.dayGap,
        children: [
          for (final d in days)
            Builder(
              builder: (context) {
                final open = dayIsOpen(d.value, now);
                return SizedBox(
                  width: width,
                  child: SellPick(
                    chosen: d.value == date,
                    open: open,
                    label: '${d.name}, ${d.day}',
                    onTap: () => onDate(d.value),
                    height: _height(text, ink, scaler),
                    radius: AppSell.dayR,
                    side: AppSell.daySide,
                    builder: (ink) => Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          d.name,
                          maxLines: 1,
                          style: AppSell.dayName(text, ink),
                        ),
                        Text(
                          d.day,
                          maxLines: 1,
                          style: AppSell.dayDate(text, ink),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  static double _height(AppTextStyles text, Color ink, TextScaler scaler) {
    double lines(TextScaler by) =>
        AppMarket.line(AppSell.dayName(text, ink), by) +
        AppMarket.line(AppSell.dayDate(text, ink), by);
    return AppSell.day.height + lines(scaler) - lines(TextScaler.noScaling);
  }
}

/// The slots of a day, two side by side, or under each other where the words need
/// it.
class SellSlots extends StatelessWidget {
  final String? date;
  final String? slot;
  final DateTime now;
  final ValueChanged<String> onSlot;

  const SellSlots({
    super.key,
    required this.date,
    required this.slot,
    required this.now,
    required this.onSlot,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final style = AppSell.slotWords(
        context.text,
        AppMarket.ink(context.text),
      );
      final scaler = MediaQuery.textScalerOf(context);
      final half = (box.maxWidth - AppSell.slotGap) / 2;
      final beside = kSlots.every(
        (s) =>
            labelWidth(context, s.$2, style, scaler) + AppSell.slotSide * 2 <=
            half,
      );
      return Wrap(
        spacing: AppSell.slotGap,
        runSpacing: AppSell.slotGap,
        children: [
          for (final (value, words) in kSlots)
            SizedBox(
              width: beside ? half : box.maxWidth,
              child: SellPick(
                chosen: value == slot,
                open: date == null || slotIsOpen(date!, value, now),
                label: words,
                onTap: () => onSlot(value),
                height: AppSell.slot,
                radius: AppSell.slotR,
                side: AppSell.slotSide,
                builder: (ink) =>
                    Text(words, style: AppSell.slotWords(context.text, ink)),
              ),
            ),
        ],
      );
    },
  );
}

/// How to be paid: three of the same width.
class SellPayouts extends StatelessWidget {
  final String payout;
  final ValueChanged<String> onPayout;

  const SellPayouts({super.key, required this.payout, required this.onPayout});

  static const _ways = [('upi', 'UPI'), ('bank', 'Bank'), ('cash', 'Cash')];

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSell.slotGap,
    children: [
      for (final (value, words) in _ways)
        Expanded(
          child: SellPick(
            chosen: value == payout,
            label: words,
            onTap: () => onPayout(value),
            height: AppSell.slot,
            radius: AppSell.slotR,
            side: AppSell.slotSide,
            builder: (ink) => FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                words,
                maxLines: 1,
                style: AppSell.slotWords(context.text, ink),
              ),
            ),
          ),
        ),
    ],
  );
}
