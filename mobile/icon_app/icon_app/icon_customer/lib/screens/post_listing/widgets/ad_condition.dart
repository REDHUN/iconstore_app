import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart' show AppHaptics;
import '../../../common/widgets/marketplace_widgets.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';
import '../../repair_landing/widgets/repair_card.dart';
import '../../sell_start/widgets/sell_radio.dart';

/// The four conditions in one card. None is chosen beforehand.
class AdConditions extends StatelessWidget {
  final String? chosen;
  final ValueChanged<String> onChoose;

  const AdConditions({super.key, required this.chosen, required this.onChoose});

  @override
  Widget build(BuildContext context) => RepairCard(
    radius: AppSell.cardR,
    padding: AppNewAd.conditionsPad,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final MapEntry(:key, value: (name, line))
            in kMarketplaceConditions.entries)
          _row(context, key, name, line),
      ],
    ),
  );

  Widget _row(BuildContext context, String key, String name, String line) {
    void tap() {
      AppHaptics.tap();
      onChoose(key);
    }

    final pale = AppSell.pale(context.colors);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: key == chosen,
      button: true,
      label: '$name, $line',
      onTap: tap,
      excludeSemantics: true,
      child: AppPressable(
        onTap: tap,
        child: AnimatedContainer(
          duration: AppMotion.of(context, AppMotion.press),
          constraints: const BoxConstraints(minHeight: AppNewAd.condition),
          padding: AppNewAd.conditionPad,
          decoration: BoxDecoration(
            color: key == chosen ? pale : pale.withValues(alpha: 0),
            borderRadius: AppNewAd.conditionR,
          ),
          child: Row(
            children: [
              SellRadio(chosen: key == chosen),
              const SizedBox(width: AppNewAd.conditionGap),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppNewAd.rowName(context.text)),
                    Text(line, style: AppNewAd.rowLine(context.text)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The bill and the box: two questions of yes or no, side by side, or under each
/// other for large words.
class AdExtras extends StatelessWidget {
  final bool bill;
  final bool box;
  final ValueChanged<bool> onBill;
  final ValueChanged<bool> onBox;

  const AdExtras({
    super.key,
    required this.bill,
    required this.box,
    required this.onBill,
    required this.onBox,
  });

  @override
  Widget build(BuildContext context) {
    final cards = [
      _Extra(
        glyph: AppGlyph.receipt,
        words: 'Original bill available',
        on: bill,
        onChanged: onBill,
      ),
      _Extra(
        glyph: AppGlyph.box,
        words: 'Box and accessories included',
        on: box,
        onChanged: onBox,
      ),
    ];
    return MediaQuery.textScalerOf(context).scale(1) > AppSell.roomyScale
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSell.gap,
            children: cards,
          )
        : IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSell.gap,
              children: [for (final card in cards) Expanded(child: card)],
            ),
          );
  }
}

class _Extra extends StatelessWidget {
  final AppGlyph glyph;
  final String words;
  final bool on;
  final ValueChanged<bool> onChanged;

  const _Extra({
    required this.glyph,
    required this.words,
    required this.on,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    void tap() {
      AppHaptics.tap();
      onChanged(!on);
    }

    return Semantics(
      checked: on,
      label: words,
      onTap: tap,
      excludeSemantics: true,
      child: AppPressable(
        onTap: tap,
        child: AnimatedContainer(
          duration: AppMotion.of(context, AppMotion.press),
          constraints: const BoxConstraints(minHeight: AppNewAd.extra),
          padding: AppNewAd.extraPad,
          decoration: BoxDecoration(
            color: on
                ? AppRepair.chosen(context.colors)
                : context.colors.surface,
            borderRadius: AppSell.cardR,
            boxShadow: context.market.cardShadow,
            border: on
                ? Border.all(
                    color: context.market.fill,
                    width: AppSell.chosenLine,
                    strokeAlign: BorderSide.strokeAlignOutside,
                  )
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: AppNewAd.extraTile,
                    height: AppNewAd.extraTile,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppSell.modeGround(context.colors),
                      borderRadius: AppNewAd.extraTileR,
                    ),
                    child: AppIcon(
                      glyph,
                      size: AppNewAd.extraIcon,
                      color: AppNewAd.tileMark(context.colors),
                    ),
                  ),
                  _mark(context),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppNewAd.extraWordsTop),
                child: Text(words, style: AppNewAd.extraWords(context.text)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mark(BuildContext context) => Container(
    width: AppNewAd.extraMark,
    height: AppNewAd.extraMark,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: on ? context.market.fill : context.colors.surface,
      borderRadius: AppNewAd.extraMarkR,
      border: on
          ? null
          : Border.all(
              color: AppSell.radioRest(context.colors),
              width: AppSell.radioLine,
            ),
    ),
    child: on
        ? AppIcon(
            AppGlyph.check,
            size: AppNewAd.extraMarkIcon,
            color: context.market.onFill,
          )
        : null,
  );
}
