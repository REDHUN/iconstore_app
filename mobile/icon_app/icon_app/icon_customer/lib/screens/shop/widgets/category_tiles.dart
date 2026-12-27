import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../../ui/components/fit_labels.dart';
import '../models/home_layout_model.dart';

/// What a home tile says and opens, read off one server item.
class HomeTile {
  final String title;
  final String subtitle;
  final String? image;
  final Object? ground;
  final Object? ink;
  final GlowLight? light;
  final NavActionModel action;

  HomeTile.of(Map<String, dynamic> item)
    : title = '${item['title'] ?? item['name'] ?? ''}'.trim(),
      subtitle = _words(item['subtitle']),
      image = (item['image_url'] ?? item['image'])?.toString(),
      ground = item['bg_color'] ?? item['color'],
      ink = item['text_color'],
      light = GlowLight.fromServer(item['glow']),
      action = NavActionModel.fromJson(item['action']);

  /// Odoo sends an empty text field as `false`.
  static String _words(Object? value) =>
      value == null || value == false ? '' : '$value'.trim();

  String get spoken => [title, subtitle].where((s) => s.isNotEmpty).join(', ');
}

/// The words of a row of tiles, measured: how large they are set, how many lines
/// they take, and how tall that makes them.
///
/// Every tile in a row is given the same, so names and pictures stay level. The
/// words are set as large as the shopper asked, and the tile grows to hold them.
/// They are set smaller only when a single word is wider than its tile.
class TileWords {
  final TextScaler title;
  final TextScaler subtitle;
  final int titleLines;
  final int subtitleLines;
  final double height;

  const TileWords._({
    required this.title,
    required this.subtitle,
    required this.titleLines,
    required this.subtitleLines,
    required this.height,
  });

  static const gap = AppSpacing.s4 / 2;

  /// A name this close to fitting on one line is set that much smaller rather
  /// than broken in two.
  static const _nearly = 0.88;

  factory TileWords.of(
    BuildContext context,
    Iterable<HomeTile> tiles, {
    required double width,
    int maxSubtitleLines = 2,
  }) {
    final text = context.text;
    Iterable<String> words(Iterable<String> lines) =>
        lines.expand((line) => line.split(' '));

    final titles = tiles.map((t) => t.title);
    final size = text.cardTitle.fontSize!;
    final whole = fitLabels(
      context,
      labels: titles,
      style: text.cardTitle,
      room: width,
    );
    final broken = fitLabels(
      context,
      labels: words(titles),
      style: text.cardTitle,
      room: width,
    );
    final title = whole.scale(size) >= broken.scale(size) * _nearly
        ? whole
        : broken;
    final subtitles = tiles.map((t) => t.subtitle);
    final subtitle = fitLabels(
      context,
      labels: words(subtitles),
      style: text.caption,
      room: width,
    );

    int most(
      Iterable<String> all,
      TextStyle style,
      TextScaler scaler,
      int max,
    ) => all.fold(
      0,
      (most, line) => math.max(
        most,
        linesOf(context, line, style, width: width, scaler: scaler, max: max),
      ),
    );
    final titleLines = most(titles, text.cardTitle, title, 2);
    final subtitleLines = most(
      subtitles,
      text.caption,
      subtitle,
      maxSubtitleLines,
    );

    double tall(TextStyle style, TextScaler scaler, int lines) =>
        (scaler.scale(style.fontSize!) * style.height!).ceilToDouble() * lines;
    return TileWords._(
      title: title,
      subtitle: subtitle,
      titleLines: titleLines,
      subtitleLines: subtitleLines,
      height:
          tall(text.cardTitle, title, titleLines) +
          (subtitleLines == 0
              ? 0
              : gap + tall(text.caption, subtitle, subtitleLines)),
    );
  }

  /// How tall they are in the drawing, which every tile height was taken from.
  static double drawn(BuildContext context, {required int subtitleLines}) {
    final text = context.text;
    double line(TextStyle style) => style.fontSize! * style.height!;
    return line(text.cardTitle) +
        (subtitleLines == 0 ? 0 : gap + line(text.caption) * subtitleLines);
  }
}

/// A tile's name and the line under it, as [TileWords] measured them.
class TileText extends StatelessWidget {
  final HomeTile tile;
  final TileWords words;
  final Color ink;

  const TileText({
    super.key,
    required this.tile,
    required this.words,
    required this.ink,
  });

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tile.title,
          maxLines: words.titleLines,
          overflow: TextOverflow.ellipsis,
          textScaler: words.title,
          style: text.cardTitle.copyWith(color: ink),
        ),
        if (tile.subtitle.isNotEmpty) ...[
          const SizedBox(height: TileWords.gap),
          Text(
            tile.subtitle,
            maxLines: words.subtitleLines,
            overflow: TextOverflow.ellipsis,
            textScaler: words.subtitle,
            style: text.caption.copyWith(color: AppHome.quiet(ink)),
          ),
        ],
      ],
    );
  }
}

/// Shop by Category in the new home design: tall tiles in the brand's tint, the
/// name top left, the phone under it, and one soft light behind the phone.
class CategoryTileRow extends StatelessWidget {
  final List<HomeTile> tiles;

  /// How much of the row each tile takes, as the layout asked.
  final List<int> spans;
  final ValueChanged<NavActionModel> onAction;

  const CategoryTileRow({
    super.key,
    required this.tiles,
    required this.spans,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final large = tiles.length <= 2;
    final inset = large ? AppHome.tileInset : AppHome.tileInsetSmall;

    return LayoutBuilder(
      builder: (context, box) {
        final total = spans.fold(0, (sum, span) => sum + span);
        final free = box.maxWidth - AppSpacing.grid * (tiles.length - 1);
        final narrowest = free * spans.reduce(math.min) / total;
        final words = TileWords.of(
          context,
          tiles,
          width: narrowest - inset * 2,
        );
        final drawn = TileWords.drawn(context, subtitleLines: large ? 1 : 0);
        return SizedBox(
          height:
              (large ? AppHome.tileLarge : AppHome.tileSmall) +
              math.max(0, words.height - drawn),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < tiles.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.grid),
                Expanded(
                  flex: spans[i],
                  child: _CategoryTile(
                    tile: tiles[i],
                    words: words,
                    inset: inset,
                    gap: large ? AppSpacing.s16 : AppSpacing.s8,
                    onAction: onAction,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final HomeTile tile;
  final TileWords words;
  final double inset;

  /// Between the words and the phone.
  final double gap;
  final ValueChanged<NavActionModel> onAction;

  const _CategoryTile({
    required this.tile,
    required this.words,
    required this.inset,
    required this.gap,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ink = AppPalette.fromHex(tile.ink, colors.textPrimary);
    return HomeTilePress(
      tile: tile,
      onAction: onAction,
      child: ColoredBox(
        color: AppPalette.fromHex(tile.ground, colors.surfaceMuted),
        child: SoftGlow(
          light: tile.light,
          child: Padding(
            padding: EdgeInsets.all(inset),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: words.height,
                  child: TileText(tile: tile, words: words, ink: ink),
                ),
                SizedBox(height: gap),
                Expanded(
                  child: TilePicture(
                    tile.image,
                    alignment: Alignment.bottomCenter,
                    fallback: Center(
                      child: AppIcon(
                        AppGlyph.phone,
                        size: AppSize.control,
                        color: AppHome.halo(ink),
                      ),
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

/// The press, the corners and the spoken name of a home tile. A tile that opens
/// nothing is a picture: it does not sink under a finger and is not called a
/// button.
class HomeTilePress extends StatelessWidget {
  final HomeTile tile;
  final ValueChanged<NavActionModel> onAction;
  final Widget child;

  const HomeTilePress({
    super.key,
    required this.tile,
    required this.onAction,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final body = ClipRRect(borderRadius: AppRadius.panelR, child: child);
    if (tile.action.type == 'none') {
      return Semantics(
        label: tile.spoken,
        container: true,
        child: ExcludeSemantics(child: body),
      );
    }
    return AppPressableCard(
      onTap: () => onAction(tile.action),
      semanticLabel: tile.spoken,
      child: body,
    );
  }
}
