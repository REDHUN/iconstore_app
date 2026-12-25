import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../models/home_layout_model.dart';
import 'category_tiles.dart';

/// Find Your Kind of Phone: one tall picture with two short ones beside it.
///
/// The server's first tile is the tall one. More than three repeat the pattern,
/// and one or two left over make a short row of their own.
class FeatureTiles extends StatelessWidget {
  final List<HomeTile> tiles;
  final ValueChanged<NavActionModel> onAction;

  const FeatureTiles({super.key, required this.tiles, required this.onAction});

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _build(context, box.maxWidth));

  Widget _build(BuildContext context, double width) {
    final tile = (width - AppSpacing.grid) / 2;
    // The words keep to the half the phone leaves clear. The tall picture is
    // clear right across its top, which is where large type goes.
    final half = tile * AppHome.featureWords - AppHome.tileInset;
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.15;
    final tallRoom = large
        ? tile - AppHome.tileInset * 2
        : math.max(half, AppHome.featureTallWords);
    final shorts = [
      for (var i = 0; i < tiles.length; i++)
        if (i % 3 != 0 || tiles.length - i < 3) tiles[i],
    ];
    final words = TileWords.of(
      context,
      shorts,
      width: half,
      maxSubtitleLines: 3,
    );
    final drawn = TileWords.drawn(context, subtitleLines: 2);
    final short = AppHome.featureShort + math.max(0, words.height - drawn);
    // Two short ones and the gap between them, whatever the type does.
    final tall = short * 2 + AppSpacing.grid;

    final groups = <Widget>[];
    var i = 0;
    while (i < tiles.length) {
      final left = tiles.length - i;
      if (left >= 3) {
        groups.add(
          SizedBox(
            height: tall,
            child: _row(
              _tile(
                tiles[i],
                TileWords.of(
                  context,
                  [tiles[i]],
                  width: tallRoom,
                  maxSubtitleLines: 3,
                ),
                tallRoom,
              ),
              Column(
                children: [
                  Expanded(child: _tile(tiles[i + 1], words, half)),
                  const SizedBox(height: AppSpacing.grid),
                  Expanded(child: _tile(tiles[i + 2], words, half)),
                ],
              ),
            ),
          ),
        );
        i += 3;
      } else {
        groups.add(
          SizedBox(
            height: short,
            child: left == 2
                ? _row(
                    _tile(tiles[i], words, half),
                    _tile(tiles[i + 1], words, half),
                  )
                : _tile(tiles[i], words, half),
          ),
        );
        i += left;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var g = 0; g < groups.length; g++) ...[
          if (g > 0) const SizedBox(height: AppSpacing.grid),
          groups[g],
        ],
      ],
    );
  }

  Widget _row(Widget a, Widget b) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(child: a),
      const SizedBox(width: AppSpacing.grid),
      Expanded(child: b),
    ],
  );

  Widget _tile(HomeTile tile, TileWords words, double room) =>
      _FeatureTile(tile: tile, words: words, room: room, onAction: onAction);
}

class _FeatureTile extends StatelessWidget {
  final HomeTile tile;
  final TileWords words;

  /// How wide the words may be.
  final double room;
  final ValueChanged<NavActionModel> onAction;

  const _FeatureTile({
    required this.tile,
    required this.words,
    required this.room,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return HomeTilePress(
      tile: tile,
      onAction: onAction,
      child: ColoredBox(
        // The picture's own ground, so the words can be read before it comes
        // and if it never does.
        color: AppPalette.fromHex(tile.ground, colors.surfaceMuted),
        child: Stack(
          fit: StackFit.expand,
          children: [
            TilePicture(tile.image, fit: BoxFit.cover),
            Positioned(
              left: AppHome.tileInset,
              top: AppHome.tileInset,
              width: room,
              child: TileText(
                tile: tile,
                words: words,
                ink: AppPalette.fromHex(tile.ink, colors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
