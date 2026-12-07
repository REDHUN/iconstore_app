import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../screens/cart/cart_screen.dart';
import '../../state/cart_state.dart';
import 'common.dart';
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

/// Add-to-cart control on a store product card, wired to [CartState].
class StoreCartAction extends StatelessWidget {
  final Map<String, dynamic> product;

  const StoreCartAction({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final inCart = context.select<CartState, bool>(
      (cart) => cart.items.any((i) => i.productId == product['id']),
    );
    return IconAddToCartButton(
      inCart: inCart,
      onTap: () {
        if (inCart) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CartScreen()),
          );
          return;
        }
        context.read<CartState>().add(
          CartItem(
            productId: product['id'] as int,
            name: '${product['name'] ?? ''}',
            image: product['image'] as String?,
            price: ((product['price'] ?? 0) as num).toDouble(),
          ),
        );
        showMessage(context, 'Added to your cart', success: true);
      },
    );
  }
}

/// Store product card delegating rendering to [IconProductCard] and actions via callbacks.
class StoreProductCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final IconProductCardStyle style;
  final bool showCartAction;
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
    this.showCartAction = true,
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
      action: showCartAction ? StoreCartAction(product: product) : null,
      heroTag: heroTag,
      onTap: onTap,
      videoDuration: videoDuration,
      onPlayVideo: onPlayVideo,
    );
  }
}
