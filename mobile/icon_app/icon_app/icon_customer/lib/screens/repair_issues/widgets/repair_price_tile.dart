import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';
import '../../../ui/components/fit_labels.dart';
import '../../repair_landing/widgets/repair_card.dart';
import '../../repair_landing/widgets/repair_issue_visual.dart';
import 'repair_about.dart';

double _scaleOf(BuildContext context, TextStyle style) =>
    MediaQuery.textScalerOf(context).scale(style.fontSize!) / style.fontSize!;

Widget _tile(
  BuildContext context,
  RepairLine line, {
  required Size size,
  required BorderRadius radius,
  required double picture,
  required double icon,
}) => Container(
  width: size.width,
  height: size.height,
  alignment: Alignment.center,
  decoration: BoxDecoration(
    color: AppRepair.tile(context.colors),
    borderRadius: radius,
  ),
  child: RepairIssueVisual(
    issue: line.issue,
    size: picture,
    iconSize: icon,
    iconColor: context.market.mark,
  ),
);

/// ─────────────────────────────────────────────────────────────────────────────
/// A service with its price for this phone. The whole card adds it and takes it
/// off again, and nothing in it moves when it does.
/// ─────────────────────────────────────────────────────────────────────────────
class RepairPriceTile extends StatelessWidget {
  final RepairLine line;
  final bool selected;
  final VoidCallback onTap;

  const RepairPriceTile({
    super.key,
    required this.line,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final text = context.text;
      final width = box.maxWidth;
      final nameStyle = AppRepair.pricedName(text);
      final roomy = _scaleOf(context, nameStyle) > AppRepair.roomyScale;
      final tile = width < AppRepair.pricedNarrow
          ? AppRepair.pricedTileNarrow
          : AppRepair.pricedTile.width;
      final left = AppRepair.pricedPad + tile + AppRepair.pricedGap;

      // The name, and after it the i with the room to tap it in.
      const infoRoom =
          AppRepair.infoGap + (AppRepair.info + AppRepair.infoTap) / 2;
      final nameRoom = width - left - infoRoom;
      final nameWords = roomy
          ? fitWords(
              context,
              labels: [line.name],
              style: nameStyle,
              room: nameRoom,
            )
          : fitLabels(
              context,
              labels: [line.name],
              style: nameStyle,
              room: nameRoom,
            );
      final nameLine = AppMarket.line(nameStyle, nameWords);
      final top = _top(context, nameLine);
      final nameWidth = _widest(
        context,
        line.name,
        nameStyle,
        nameWords,
        nameRoom,
      );

      // The words beside the button keep clear of its wider form.
      final buttonWidth = _AddButton.widthOf(context);
      final under =
          width -
          left -
          AppRepair.pricedPad -
          (roomy ? 0 : buttonWidth + AppSpacing.s8);

      final card = AppPressable(
        onTap: () {
          AppHaptics.tap();
          onTap();
        },
        semanticLabel: [
          '${selected ? 'Added' : 'Add'}: ${line.name}',
          line.price > 0 ? 'from ${inr(line.price)}' : _onVisit,
          if (line.promise.isNotEmpty) line.promise,
        ].join(', '),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: AppRepair.flowCardR,
            border: Border.all(
              color: selected ? context.market.mark : AppPalette.transparent,
              width: AppRepair.pricedLine,
              strokeAlign: BorderSide.strokeAlignOutside,
            ),
          ),
          child: RepairCard(
            radius: AppRepair.flowCardR,
            color: selected ? AppRepair.chosen(context.colors) : null,
            child: Stack(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppRepair.priced,
                    minWidth: double.infinity,
                  ),
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: left,
                      top: top,
                      right: AppRepair.pricedPad,
                      bottom: AppRepair.pricedPad,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: nameRoom,
                          child: Text(
                            line.name,
                            style: nameStyle,
                            textScaler: nameWords,
                          ),
                        ),
                        const SizedBox(height: AppRepair.pricedLineTop),
                        SizedBox(width: under, child: _price(context, under)),
                        if (line.promise.isNotEmpty) ...[
                          const SizedBox(height: AppRepair.pricedLineTop),
                          SizedBox(
                            width: under,
                            child: _warranty(context, under),
                          ),
                        ],
                        if (roomy) ...[
                          const SizedBox(height: AppRepair.addTop),
                          Align(
                            alignment: Alignment.centerRight,
                            child: _AddButton(added: selected),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: AppRepair.pricedPad,
                  top: AppRepair.pricedPad,
                  child: _tile(
                    context,
                    line,
                    size: Size(tile, AppRepair.pricedTile.height),
                    radius: AppRepair.pricedTileR,
                    picture:
                        AppRepair.pricedPicture *
                        tile /
                        AppRepair.pricedTile.width,
                    icon: AppRepair.icon,
                  ),
                ),
                if (!roomy)
                  Positioned(
                    right: AppRepair.pricedPad,
                    bottom: AppRepair.pricedPad,
                    child: _AddButton(added: selected),
                  ),
              ],
            ),
          ),
        ),
      );
      return Stack(
        clipBehavior: Clip.none,
        children: [
          card,
          RepairInfoButton.at(
            line,
            x: left + nameWidth + AppRepair.infoGap,
            middle: top + nameLine / 2,
          ),
        ],
      );
    },
  );

  /// The lines stand in the middle of the card, with or without a warranty.
  double _top(BuildContext context, double nameLine) {
    final scaler = MediaQuery.textScalerOf(context);
    final text = context.text;
    final lines =
        nameLine +
        AppRepair.pricedLineTop +
        AppMarket.line(AppRepair.price(text), scaler) +
        (line.promise.isEmpty
            ? 0
            : AppRepair.pricedLineTop +
                  AppMarket.line(AppRepair.warranty(text), scaler));
    return ((AppRepair.priced - lines) / 2).clamp(
      AppRepair.pricedPad,
      AppRepair.priced,
    );
  }

  static const _onVisit = 'Quote after inspection';

  Widget _price(BuildContext context, double room) {
    final text = context.text;
    if (line.price <= 0) return Text(_onVisit, style: AppRepair.under(text));
    final price = Text.rich(
      TextSpan(
        text: 'from ',
        children: [
          TextSpan(text: inr(line.price), style: AppRepair.price(text)),
        ],
      ),
      maxLines: 1,
      style: AppRepair.from(text),
    );
    return Wrap(
      spacing: AppRepair.priceGap,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        FittedBox(fit: BoxFit.scaleDown, child: price),
        if (line.was > 0) Text(inr(line.was), style: text.priceWas),
        if (line.percentOff > 0)
          Text('${line.percentOff}% OFF', style: AppRepair.off(text)),
      ],
    );
  }

  Widget _warranty(BuildContext context, double room) {
    final style = AppRepair.warranty(context.text);
    final words = fitLabels(
      context,
      labels: [line.warranty],
      style: style,
      room: room - AppRepair.tick - AppRepair.tickGap,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: AppMarket.line(style, words),
          child: AppIcon(
            AppGlyph.check,
            size: AppRepair.tick,
            color: style.color,
          ),
        ),
        const SizedBox(width: AppRepair.tickGap),
        Expanded(
          child: Text(line.promise, style: style, textScaler: words),
        ),
      ],
    );
  }
}

/// How wide [words] come out, on as many lines as they take in [room].
double _widest(
  BuildContext context,
  String words,
  TextStyle style,
  TextScaler scaler,
  double room,
) {
  final painter = TextPainter(
    text: TextSpan(text: words, style: style),
    textDirection: Directionality.of(context),
    textScaler: scaler,
  )..layout(maxWidth: room);
  final width = painter.computeLineMetrics().fold(
    0.0,
    (most, line) => line.width > most ? line.width : most,
  );
  painter.dispose();
  return width;
}

/// "Add", and "Added" with a tick. It is drawn only: the card takes the tap.
class _AddButton extends StatelessWidget {
  final bool added;

  const _AddButton({required this.added});

  /// How wide the wider of the two is.
  static double widthOf(BuildContext context) =>
      labelWidth(
        context,
        'Added',
        AppRepair.addWords(context.text, AppPalette.white),
        MediaQuery.textScalerOf(context),
      ) +
      AppRepair.addTick +
      AppRepair.addTickGap +
      AppRepair.addPad * 2 +
      1;

  @override
  Widget build(BuildContext context) {
    final market = context.market;
    final on = added ? market.onFill : market.mark;
    return Container(
      constraints: BoxConstraints(
        minHeight: AppRepair.add,
        minWidth: added ? widthOf(context) : AppRepair.addLeast,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppRepair.addPad),
      decoration: BoxDecoration(
        color: added ? market.fill : context.colors.surface,
        borderRadius: AppRadius.chipR,
        border: Border.all(
          color: added ? market.fill : market.mark,
          width: AppRepair.addLine,
          strokeAlign: BorderSide.strokeAlignInside,
        ),
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (added) ...[
              AppIcon(AppGlyph.check, size: AppRepair.addTick, color: on),
              const SizedBox(width: AppRepair.addTickGap),
            ],
            Text(
              added ? 'Added' : 'Add',
              style: AppRepair.addWords(context.text, on),
            ),
          ],
        ),
      ),
    );
  }
}

/// A service without a price for this phone: a row of one card.
class RepairQuoteRow extends StatelessWidget {
  final RepairLine line;
  final bool selected;
  final VoidCallback onTap;

  const RepairQuoteRow({
    super.key,
    required this.line,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final style = AppRepair.quoteName(context.text);
      final small = AppRepair.warranty(context.text);
      const left = AppRepair.quoteSide + AppRepair.quoteTile + AppSpacing.s12;
      const right = AppRepair.quoteAddSide + AppRepair.quoteAdd;
      const infoRoom = AppRepair.infoGap + AppRepair.info + AppRepair.infoEnd;
      final room = box.maxWidth - left - right - infoRoom;
      final words = fitWords(
        context,
        labels: [line.name],
        style: style,
        room: room,
      );
      final lines = linesOf(
        context,
        line.name,
        style,
        width: room,
        max: 9,
        scaler: words,
      );
      final nameHeight = AppMarket.line(style, words) * lines;
      final scaler = MediaQuery.textScalerOf(context);
      final warrantyRoom = box.maxWidth - left - right - AppSpacing.s8;
      final promise = line.promise.isEmpty
          ? 0.0
          : AppRepair.quoteWarrantyTop +
                AppMarket.line(small, scaler) *
                    linesOf(
                      context,
                      line.promise,
                      small,
                      width: warrantyRoom,
                      max: 9,
                    );
      final height = [
        AppRepair.quote,
        nameHeight + promise + AppRepair.quoteFoot * 2,
      ].reduce((a, b) => a > b ? a : b);
      final top = (height - nameHeight - promise) / 2;

      return SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(
              child: AppPressable(
                onTap: () {
                  AppHaptics.tap();
                  onTap();
                },
                scale: 1,
                semanticLabel: '${selected ? 'Added' : 'Add'}: ${line.name}',
                child: ColoredBox(
                  color: selected
                      ? AppRepair.chosen(context.colors)
                      : context.colors.surface,
                  child: Stack(
                    children: [
                      Positioned(
                        left: AppRepair.quoteSide,
                        top: (height - AppRepair.quoteTile) / 2,
                        child: _tile(
                          context,
                          line,
                          size: const Size.square(AppRepair.quoteTile),
                          radius: AppRepair.quoteTileR,
                          picture: AppRepair.quotePicture,
                          icon: AppRepair.quoteIcon,
                        ),
                      ),
                      Positioned(
                        left: left,
                        top: top,
                        width: room,
                        child: Text(line.name, style: style, textScaler: words),
                      ),
                      if (promise > 0)
                        Positioned(
                          left: left,
                          top: top + nameHeight + AppRepair.quoteWarrantyTop,
                          width: warrantyRoom,
                          child: Text(line.promise, style: small),
                        ),
                      Positioned(
                        right: AppRepair.quoteAddSide,
                        top: (height - AppRepair.quoteAdd) / 2,
                        child: _round(context),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            RepairInfoButton.at(
              line,
              x:
                  left +
                  _widest(context, line.name, style, words, room) +
                  AppRepair.infoGap,
              middle: top + nameHeight / 2,
            ),
          ],
        ),
      );
    },
  );

  Widget _round(BuildContext context) {
    final market = context.market;
    return Container(
      width: AppRepair.quoteAdd,
      height: AppRepair.quoteAdd,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? market.fill : context.colors.surface,
        border: Border.all(
          color: selected ? market.fill : market.mark,
          width: AppRepair.addLine,
        ),
      ),
      child: AppIcon(
        selected ? AppGlyph.check : AppGlyph.plus,
        size: AppRepair.quoteAddIcon,
        color: selected ? market.onFill : market.mark,
      ),
    );
  }
}
