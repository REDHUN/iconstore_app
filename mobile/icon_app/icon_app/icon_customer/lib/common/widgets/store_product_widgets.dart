import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../screens/cart/cart_screen.dart';
import '../../state/cart_state.dart';
import 'design/icon_primitives.dart';
import 'design/icon_product.dart';

/// Cart icon action button with its live item count for screen headers.
class CartButton extends StatelessWidget {
  final bool onDark;

  const CartButton({super.key, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final count = context.select<CartState, int>((c) => c.count);
    return IconActionButton(
      Icons.shopping_cart_outlined,
      tooltip: 'Cart',
      badge: count,
      onDark: onDark,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CartScreen()),
      ),
    );
  }
}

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
  final bool wishlisted;
  final ValueChanged<bool>? onWishlist;
  final VoidCallback onTap;
  final String? videoDuration;
  final VoidCallback? onPlayVideo;

  const StoreProductCard({
    super.key,
    required this.product,
    required this.onTap,
    this.style = IconProductCardStyle.standard,
    this.heroScope,
    this.wishlisted = false,
    this.onWishlist,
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
      wishlisted: wishlisted,
      onWishlist: onWishlist,
      heroTag: heroTag,
      onTap: onTap,
      videoDuration: videoDuration,
      onPlayVideo: onPlayVideo,
    );
  }
}
