import 'package:flutter/material.dart';

import '../../../state/wishlist_controller.dart';

/// Subscribes one product card to one product's wishlist flag.
///
/// Every home section wraps its cards in this, which is what keeps a tap on a
/// heart from redrawing the page around it: the only thing listening to that
/// product is the card showing it, so the rebuild stops at this widget.
///
/// [builder] is handed the current state and the callback that changes it, so
/// the card underneath stays a presentational widget that knows nothing about
/// where the wishlist lives.
class WishlistCard extends StatelessWidget {
  final WishlistController wishlist;
  final int productId;

  /// Builds the card. [wishlisted] is this product's current state;
  /// [onChanged] sets it.
  final Widget Function(bool wishlisted, ValueChanged<bool> onChanged) builder;

  const WishlistCard({
    super.key,
    required this.wishlist,
    required this.productId,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: wishlist.flagFor(productId),
      builder: (_, wishlisted, _) =>
          builder(wishlisted, (v) => wishlist.set(productId, v)),
    );
  }
}
