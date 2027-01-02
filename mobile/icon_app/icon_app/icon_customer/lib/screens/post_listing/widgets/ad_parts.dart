import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../../ui/components/fit_labels.dart';
import '../../repair_landing/widgets/repair_card.dart';
import '../../repair_landing/widgets/repair_phone_photo.dart';
import '../../sell_booking/widgets/sell_when.dart' show SellPick;

/// What is missing in a part of the ad, in red under it. Nothing while [words] is
/// null.
class AdWrong extends StatelessWidget {
  final String? words;

  const AdWrong(this.words, {super.key});

  @override
  Widget build(BuildContext context) => words == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: AppNewAd.wrongTop),
          child: Text(
            words!,
            style: AppNewAd.wrong(context.text, context.colors.danger),
          ),
        );
}

/// A small light square with a drawing, or with the photo of a phone.
class AdTile extends StatelessWidget {
  final Size size;
  final BorderRadius radius;
  final AppGlyph glyph;
  final double icon;

  /// The colours of the page, unless given.
  final Color? ground;
  final Color? mark;

  /// The photo from the catalogue that takes the place of [glyph], and the room
  /// round it.
  final String? phone;
  final EdgeInsets phonePad;

  const AdTile({
    super.key,
    required this.size,
    required this.radius,
    required this.glyph,
    required this.icon,
    this.ground,
    this.mark,
    this.phone,
    this.phonePad = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: size.width,
    height: size.height,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: ground,
      gradient: ground == null ? AppNewAd.tileGround(context.colors) : null,
      borderRadius: radius,
    ),
    child: (phone ?? '').trim().isEmpty
        ? AppIcon(
            glyph,
            size: icon,
            color: mark ?? AppNewAd.tileMark(context.colors),
          )
        : Padding(
            padding: phonePad,
            child: RepairPhonePhoto(
              phone,
              centred: true,
              plate: AppNewAd.modelPlateR,
            ),
          ),
  );
}

/// A name and a line under it beside a tile: a card of the page, or a row of a
/// sheet.
class AdRow extends StatelessWidget {
  final Widget tile;
  final String name;
  final String? line;
  final VoidCallback onTap;
  final double height;
  final EdgeInsets padding;

  /// The style of [name], unless it is the one of a card.
  final TextStyle? style;

  const AdRow({
    super.key,
    required this.tile,
    required this.name,
    this.line,
    required this.onTap,
    required this.height,
    required this.padding,
    this.style,
  });

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: onTap,
    semanticLabel: [name, ?line].join(', '),
    child: _row(context),
  );

  Widget _row(BuildContext context, {bool arrow = false}) => Container(
    constraints: BoxConstraints(minHeight: height),
    padding: padding,
    child: Row(
      children: [
        tile,
        const SizedBox(width: AppNewAd.rowGap),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, box) {
                  final style = this.style ?? AppNewAd.rowName(context.text);
                  return Text(
                    name,
                    style: style,
                    // No word of a long place is broken.
                    textScaler: fitWords(
                      context,
                      labels: [name],
                      style: style,
                      room: box.maxWidth,
                    ),
                  );
                },
              ),
              if (line case final line?)
                Text(line, style: AppNewAd.rowLine(context.text)),
            ],
          ),
        ),
        if (arrow) ...[
          const SizedBox(width: AppNewAd.rowEnd),
          AppIcon(
            AppGlyph.chevronRight,
            size: AppNewAd.rowArrow,
            color: context.market.quiet,
          ),
        ],
      ],
    ),
  );
}

/// An [AdRow] on a white card, with an arrow.
class AdCard extends AdRow {
  const AdCard({
    super.key,
    required super.tile,
    required super.name,
    super.line,
    required super.onTap,
    required super.height,
    required super.padding,
  });

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: onTap,
    semanticLabel: [name, ?line].join(', '),
    child: RepairCard(radius: AppSell.cardR, child: _row(context, arrow: true)),
  );
}

/// One of a few short words: the sizes, and how old the phone is. None has to be
/// chosen.
class AdPicks extends StatelessWidget {
  final List<String> choices;
  final String? chosen;
  final ValueChanged<String> onPick;

  const AdPicks({
    super.key,
    required this.choices,
    required this.chosen,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final columns = AppRepair.cards(
        box.maxWidth,
        MediaQuery.textScalerOf(context).scale(1),
      );
      final words = fitLabels(
        context,
        labels: choices,
        style: AppNewAd.pickWords(context.text, AppMarket.ink(context.text)),
        room:
            (box.maxWidth - AppNewAd.gap * (columns - 1)) / columns -
            AppNewAd.pickSide * 2,
      );
      return RepairGrid(
        count: choices.length,
        columns: columns,
        gap: AppNewAd.gap,
        lineGap: AppNewAd.gap,
        builder: (context, i) => SellPick(
          chosen: choices[i] == chosen,
          label: choices[i],
          onTap: () => onPick(choices[i]),
          height: AppNewAd.pick,
          radius: AppNewAd.pickR,
          side: AppNewAd.pickSide,
          builder: (ink) => Text(
            choices[i],
            maxLines: 1,
            textScaler: words,
            style: AppNewAd.pickWords(context.text, ink),
          ),
        ),
      );
    },
  );
}

/// What is on a sheet of the page: its name with a Close button, and rows.
class AdSheet extends StatelessWidget {
  final String title;
  final List<Widget> rows;

  const AdSheet({super.key, required this.title, required this.rows});

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: AppNewAd.sheetPad,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHead(title),
          const SizedBox(height: AppNewAd.sheetTop),
          ...rows,
        ],
      ),
    ),
  );
}

/// A row of an [AdSheet].
class AdSheetRow extends StatelessWidget {
  final AppGlyph glyph;
  final String name;
  final String? line;
  final Color? color;
  final VoidCallback onTap;

  const AdSheetRow({
    super.key,
    required this.glyph,
    required this.name,
    this.line,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => AdRow(
    tile: AdTile(
      size: AppNewAd.sheetTile,
      radius: AppNewAd.sheetTileR,
      glyph: glyph,
      icon: AppNewAd.sheetIcon,
      ground: AppSell.pale(context.colors),
      mark: color,
    ),
    name: name,
    line: line,
    style: AppNewAd.sheetWords(
      context.text,
      color ?? AppMarket.ink(context.text),
    ),
    onTap: onTap,
    height: AppNewAd.sheetRow,
    padding: AppNewAd.sheetRowPad,
  );
}
