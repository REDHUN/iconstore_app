import 'package:flutter/material.dart';

import 'design/icon_product.dart';

/// Store product card delegating rendering to [IconProductCard].
///
/// A card has no add-to-cart of its own. A phone is sold in colours, storage
/// sizes and conditions that carry their own stock and their own price, so the
/// line to order is only known once one is picked: the card opens the product
/// page, which is where the bag is filled from.
class StoreProductCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final IconProductCardStyle style;
  final String? heroScope;
  final VoidCallback onTap;
  final String? videoDuration;
  final VoidCallback? onPlayVideo;

  const StoreProductCard({
    super.key,
    required this.product,
    required this.onTap,
    this.style = IconProductCardStyle.standard,
    this.heroScope,
    this.videoDuration,
    this.onPlayVideo,
  });

  @override
  Widget build(BuildContext context) {
    final heroTag = heroScope == null
        ? null
        : 'product-image-$heroScope-${product['id']}';
    return IconProductCard(
      product: product,
      style: style,
      heroTag: heroTag,
      onTap: onTap,
      videoDuration: videoDuration,
      onPlayVideo: onPlayVideo,
    );
  }
}
