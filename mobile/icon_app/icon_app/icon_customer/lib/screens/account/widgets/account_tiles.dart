import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/app_surface.dart';
import '../../../ui/components/drawing.dart';
import '../../../ui/components/fit_labels.dart';

/// One tile of "Your activity".
typedef AccountTile = ({
  String name,
  AccountPicture picture,
  VoidCallback onTap,
});

/// "Your activity": two tiles over half the width, and three in a row under
/// them. Large words get tiles over the whole width, under each other.
class AccountTiles extends StatelessWidget {
  final List<AccountTile> large;
  final List<AccountTile> small;

  const AccountTiles({super.key, required this.large, required this.small});

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final scaler = MediaQuery.textScalerOf(context);

    return LayoutBuilder(
      builder: (context, box) {
        double share(int parts) =>
            (box.maxWidth - AppAccount.gap * (parts - 1)) / parts;
        // Whether no word of them has to be broken.
        bool fits(List<AccountTile> tiles, TextStyle style, double room) =>
            tiles
                .expand((tile) => tile.name.split(' '))
                .every(
                  (word) => labelWidth(context, word, style, scaler) <= room,
                );

        final halfRoom =
            share(large.length) - AppAccount.halfNamePad.horizontal;
        final thirdRoom = share(small.length) - AppAccount.thirdSide * 2;
        // Large words, or a name of three lines, would reach the picture.
        final under =
            scaler.scale(1) > AppAccount.halfScale ||
            large.any(
              (tile) =>
                  linesOf(
                    context,
                    tile.name,
                    AppAccount.halfName(text),
                    width: halfRoom,
                    max: AppAccount.halfLines + 1,
                  ) >
                  AppAccount.halfLines,
            );
        return Column(
          children: [
            _row(
              large,
              beside: fits(large, AppAccount.halfName(text), halfRoom),
              tile: (tile) => _Half(tile, under: under),
            ),
            const SizedBox(height: AppAccount.gap),
            _row(
              small,
              beside: fits(small, AppAccount.thirdName(text), thirdRoom),
              tile: (tile) => _Third(
                tile,
                // On one line where they nearly fit on it, all of one size.
                scaler: _thirdScaler(context, thirdRoom),
              ),
            ),
          ],
        );
      },
    );
  }

  TextScaler _thirdScaler(BuildContext context, double room) {
    final style = AppAccount.thirdName(context.text);
    final scaler = MediaQuery.textScalerOf(context);
    final fit = fitLabels(
      context,
      labels: small.map((tile) => tile.name),
      style: style,
      room: room,
    );
    final size = style.fontSize!;
    return fit.scale(size) < scaler.scale(size) * AppSeller.lineLeast
        ? scaler
        : fit;
  }

  Widget _row(
    List<AccountTile> tiles, {
    required bool beside,
    required Widget Function(AccountTile) tile,
  }) {
    if (!beside) {
      return Column(
        children: [
          for (final (i, one) in tiles.indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : AppAccount.gap),
              child: _Wide(one),
            ),
        ],
      );
    }
    // One as high as the other, also when its name needs a line more.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, one) in tiles.indexed) ...[
            if (i > 0) const SizedBox(width: AppAccount.gap),
            Expanded(child: tile(one)),
          ],
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final AccountTile tile;
  final double height;
  final Widget child;

  const _Tile(this.tile, {required this.height, required this.child});

  @override
  Widget build(BuildContext context) => AppPressableCard(
    onTap: tile.onTap,
    semanticLabel: tile.name,
    child: Container(
      constraints: BoxConstraints(minHeight: height),
      decoration: softCard(context, AppAccount.tileR),
      child: child,
    ),
  );
}

/// The name at the top left, the picture at the bottom right.
class _Half extends StatelessWidget {
  final AccountTile tile;

  /// The picture is under the name, not beside its last line.
  final bool under;

  const _Half(this.tile, {required this.under});

  @override
  Widget build(BuildContext context) {
    final picture = tile.picture;
    final name = Padding(
      padding: AppAccount.halfNamePad,
      child: Text(tile.name, style: AppAccount.halfName(context.text)),
    );
    if (under) {
      return _Tile(
        tile,
        height: AppAccount.half,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            name,
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(
                  right: AppSpacing.s12,
                  bottom: AppSpacing.s8,
                ),
                child: Drawing(picture.asset, height: picture.small),
              ),
            ),
          ],
        ),
      );
    }
    return _Tile(
      tile,
      height: AppAccount.half,
      child: Stack(
        children: [
          Positioned(
            right: picture.right,
            bottom: picture.bottom,
            child: Drawing(picture.asset, height: picture.height),
          ),
          name,
        ],
      ),
    );
  }
}

/// The picture, and the name under it.
class _Third extends StatelessWidget {
  final AccountTile tile;
  final TextScaler scaler;

  const _Third(this.tile, {required this.scaler});

  @override
  Widget build(BuildContext context) => _Tile(
    tile,
    height: AppAccount.third,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppAccount.thirdSide,
        AppAccount.thirdTop,
        AppAccount.thirdSide,
        AppAccount.thirdFoot,
      ),
      child: Column(
        children: [
          SizedBox(
            height: AppAccount.thirdPicture,
            // The clear room of a file reaches past it.
            child: OverflowBox(
              maxHeight: double.infinity,
              child: Drawing(tile.picture.asset, height: tile.picture.height),
            ),
          ),
          const SizedBox(height: AppAccount.thirdNameTop),
          Text(
            tile.name,
            textAlign: TextAlign.center,
            textScaler: scaler,
            style: AppAccount.thirdName(context.text),
          ),
        ],
      ),
    ),
  );
}

/// Over the whole width: the name, and the picture beside it.
class _Wide extends StatelessWidget {
  final AccountTile tile;

  const _Wide(this.tile);

  @override
  Widget build(BuildContext context) => _Tile(
    tile,
    height: AppAccount.wide,
    child: Padding(
      padding: AppAccount.widePad,
      child: Row(
        children: [
          Expanded(
            child: Text(tile.name, style: AppAccount.halfName(context.text)),
          ),
          const SizedBox(width: AppAccount.rowEnd),
          SizedBox.fromSize(
            size: AppAccount.widePicture,
            child: OverflowBox(
              maxWidth: double.infinity,
              maxHeight: double.infinity,
              child: Drawing(tile.picture.asset, height: tile.picture.small),
            ),
          ),
        ],
      ),
    ),
  );
}
