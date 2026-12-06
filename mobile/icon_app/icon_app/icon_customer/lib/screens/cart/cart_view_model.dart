import 'package:flutter/foundation.dart';

import '../../state/cart_state.dart';

/// Coordinates cart line mutations and undo removal with [CartState].
class CartViewModel extends ChangeNotifier {
  final CartState _cart;

  CartViewModel(this._cart);

  void setQuantity(int productId, int qty) {
    _cart.setQty(productId, qty);
  }

  /// Removes [item] from the cart and returns its prior index for optional undo.
  int removeItem(CartItem item) {
    final index = _cart.items.indexWhere((i) => i.productId == item.productId);
    if (index >= 0) _cart.remove(item.productId);
    return index;
  }

  void restoreItem(int index, CartItem item) {
    _cart.insert(index, item);
  }
}
