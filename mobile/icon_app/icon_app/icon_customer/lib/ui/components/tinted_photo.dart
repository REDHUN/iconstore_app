import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import 'app_glyph.dart';
import 'tile_picture.dart';

/// A phone's photo on a colour that runs to the edges of its box.
///
/// Most photos bring a white background with them. Multiplied by the colour
/// that white becomes the colour, so there is no box round the phone. A photo
/// with a transparent background needs none of that.
class TintedPhoto extends StatelessWidget {
  /// The product as the server sends it: its picture, its brand's tint and
  /// whether the picture has a background are read from here.
  final Map<String, dynamic> product;
  final bool soldOut;
  final EdgeInsetsGeometry padding;

  /// The same for a photo with a transparent background, which has clear room
  /// round the phone already. Left out, it is [padding].
  final EdgeInsetsGeometry? cutoutPadding;

  const TintedPhoto({
    super.key,
    required this.product,
    required this.soldOut,
    this.padding = EdgeInsets.zero,
    this.cutoutPadding,
  });

  /// The colour behind the phone. One that cannot be bought gives up its colour
  /// to those that can.
  static Color groundOf(
    BuildContext context,
    Map<String, dynamic> product, {
    required bool soldOut,
  }) => soldOut
      ? context.colors.surfaceSelected
      : AppPalette.fromHex(product['card_tint'], AppPalette.mintWash);

  @override
  Widget build(BuildContext context) {
    final photo = product['image'] as String?;
    final ground = groundOf(context, product, soldOut: soldOut);
    Widget picture = TilePicture(
      photo,
      fallback: Center(
        child: AppIcon(
          AppGlyph.phone,
          size: AppSize.control,
          color: AppHome.halo(context.colors.textPrimary),
        ),
      ),
    );
    final cutout = product['image_is_cutout'] == true;
    if (!cutout && (photo ?? '').isNotEmpty) {
      // Clipped, because the filter colours everything it is let loose on.
      picture = ClipRect(
        child: ColorFiltered(
          colorFilter: ColorFilter.mode(ground, BlendMode.multiply),
          child: picture,
        ),
      );
    }
    return ColoredBox(
      color: ground,
      child: Padding(
        padding: cutout ? cutoutPadding ?? padding : padding,
        child: soldOut
            ? Opacity(opacity: AppHome.saleSoldOut, child: picture)
            : picture,
      ),
    );
  }
}
