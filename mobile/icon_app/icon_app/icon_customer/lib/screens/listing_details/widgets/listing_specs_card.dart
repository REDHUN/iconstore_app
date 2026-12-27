import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/fit_labels.dart';
import 'listing_summary.dart';

/// One thing about the phone.
typedef ListingDetail = ({AppGlyph glyph, String label, String value});

/// ─────────────────────────────────────────────────────────────────────────────
/// The details of the phone as tiles, two in a row, and its bill and box.
///
/// What the seller did not fill in has no tile, and the last one is then as wide as
/// two. The brand is in the name of the model, so it has a tile only without one.
/// ─────────────────────────────────────────────────────────────────────────────
class ListingSpecsCard extends StatelessWidget {
  final Map<String, dynamic> listing;

  const ListingSpecsCard({super.key, required this.listing});

  static List<ListingDetail> detailsOf(Map<String, dynamic> listing) {
    String words(String key) => '${listing[key] ?? ''}'.trim();
    final model = words('model');
    return [
      (
        glyph: AppGlyph.sparkle,
        label: 'Condition',
        value: words('condition_label'),
      ),
      (
        glyph: AppGlyph.hardDrive,
        label: 'RAM / storage',
        value: words('storage'),
      ),
      (glyph: AppGlyph.calendar, label: 'Phone age', value: words('age')),
      (
        glyph: AppGlyph.phone,
        label: model.isEmpty ? 'Brand' : 'Model',
        value: model.isEmpty ? words('brand') : model,
      ),
    ].where((detail) => detail.value.isNotEmpty).toList();
  }

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final details = detailsOf(listing);
    return LayoutBuilder(
      builder: (context, box) {
        final room =
            (box.maxWidth - AppListing.tileGap) / 2 -
            AppListing.tilePad.horizontal;
        // Words may take more lines. They get smaller only when one of them is
        // itself wider than the tile: the labels all alike, a value by itself.
        TextScaler fit(Iterable<String> words, TextStyle style) =>
            fitWords(context, labels: words, style: style, room: room);
        final label = fit(
          details.map((d) => d.label),
          AppListing.tileLabel(text),
        );
        Widget tile(ListingDetail detail) => Expanded(
          child: _Tile(
            detail,
            label: label,
            value: fit([detail.value], AppListing.tileValue(text)),
          ),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ListingHeading('Details'),
            const SizedBox(height: AppListing.headingGap),
            for (var i = 0; i < details.length; i += 2) ...[
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppListing.tileGap,
                  children: [
                    tile(details[i]),
                    if (i + 1 < details.length) tile(details[i + 1]),
                  ],
                ),
              ),
              const SizedBox(height: AppListing.tileGap),
            ],
            _Papers(
              bill: listing['has_bill'] == true,
              box: listing['has_box'] == true,
            ),
          ],
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  final ListingDetail detail;
  final TextScaler label;
  final TextScaler value;

  const _Tile(this.detail, {required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: AppListing.tileHeight),
        padding: AppListing.tilePad,
        decoration: BoxDecoration(
          color: AppListing.tile(context.colors),
          borderRadius: AppListing.tileR,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcon(
              detail.glyph,
              size: AppListing.tileIcon,
              color: AppListing.mark(context.colors),
            ),
            const SizedBox(height: AppListing.tileLabelTop),
            Text(
              detail.label,
              textScaler: label,
              style: AppListing.tileLabel(text),
            ),
            Text(
              detail.value,
              textScaler: value,
              style: AppListing.tileValue(text),
            ),
          ],
        ),
      ),
    );
  }
}

/// Whether the bill and the box come with the phone: side by side, and one under
/// the other where a word would not fit beside the other half.
class _Papers extends StatelessWidget {
  final bool bill;
  final bool box;

  const _Papers({required this.bill, required this.box});

  static const _names = ['Original bill', 'Box & accessories'];

  @override
  Widget build(BuildContext context) {
    final any = bill || box;
    final style = AppListing.tileLabel(
      context.text,
    ).copyWith(color: any ? AppListing.papersMark : null);
    final line = any ? AppListing.papersLine : context.market.fieldRule;
    return Container(
      constraints: const BoxConstraints(minHeight: AppListing.papers),
      decoration: BoxDecoration(
        color: any ? AppListing.papersGround : AppListing.tile(context.colors),
        borderRadius: AppListing.tileR,
      ),
      child: LayoutBuilder(
        builder: (context, space) {
          final scaler = MediaQuery.textScalerOf(context);
          final room =
              space.maxWidth / 2 -
              AppListing.papersPad.horizontal -
              AppListing.papersCircle -
              AppListing.papersGap;
          final beside = _names
              .expand((name) => name.split(' '))
              .every(
                (word) => labelWidth(context, word, style, scaler) <= room,
              );
          final halves = [
            _Half(_names[0], yes: bill, style: style),
            _Half(_names[1], yes: box, style: style),
          ];
          if (!beside) {
            return Column(
              children: [
                halves[0],
                Container(height: AppSize.hairline, color: line),
                halves[1],
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: halves[0]),
              Container(
                width: AppSize.hairline,
                height: AppListing.papersRule,
                color: line,
              ),
              Expanded(child: halves[1]),
            ],
          );
        },
      ),
    );
  }
}

class _Half extends StatelessWidget {
  final String name;
  final bool yes;
  final TextStyle style;

  const _Half(this.name, {required this.yes, required this.style});

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: AppListing.papersPad,
      child: Row(
        children: [
          Container(
            width: AppListing.papersCircle,
            height: AppListing.papersCircle,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: yes ? AppListing.papersMark : context.colors.surface,
              shape: BoxShape.circle,
            ),
            child: AppIcon(
              yes ? AppGlyph.check : AppGlyph.minus,
              size: AppListing.papersTick,
              color: yes ? AppPalette.white : context.market.quiet,
            ),
          ),
          const SizedBox(width: AppListing.papersGap),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: style),
                Text(
                  yes ? 'Yes' : 'No',
                  style: AppListing.papersValue(context.text),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
