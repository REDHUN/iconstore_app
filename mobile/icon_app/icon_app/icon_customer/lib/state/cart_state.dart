import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

class CartItem {
  /// The product.product (variant) that is ordered. Never a product.template:
  /// the id sequences overlap, so a template id here silently resolves to an
  /// unrelated variant on the server.
  final int productId;

  /// The product.template the line came from, sent with the order so the
  /// server can refuse a pair that does not belong together.
  final int? templateId;
  final String name;
  final String? image;
  final double price;
  int qty;
  CartItem({
    required this.productId,
    this.templateId,
    required this.name,
    this.image,
    required this.price,
    this.qty = 1,
  });
}

class ExchangeSelection {
  final int variantId;
  final String deviceName;
  final List<int> optionIds;
  final double quotedPrice;

  const ExchangeSelection({
    required this.variantId,
    required this.deviceName,
    required this.optionIds,
    required this.quotedPrice,
  });
}

class CartState extends ChangeNotifier {
  String? _checkoutPayload;
  String? _checkoutKey;

  String checkoutKey(Map<String, dynamic> payload) {
    final encoded = jsonEncode(payload);
    if (encoded != _checkoutPayload) {
      final random = Random.secure();
      _checkoutKey = base64UrlEncode(
        List.generate(24, (_) => random.nextInt(256)),
      );
      _checkoutPayload = encoded;
    }
    return _checkoutKey!;
  }

  final List<CartItem> items = [];
  ExchangeSelection? _exchange;

  int get count => items.fold(0, (s, i) => s + i.qty);
  double get total => items.fold(0, (s, i) => s + i.price * i.qty);
  ExchangeSelection? get exchange => _exchange;
  double get exchangeCredit {
    final ex = _exchange;
    if (ex == null || total <= 0) return 0;
    return ex.quotedPrice > total ? total : ex.quotedPrice;
  }

  double get netTotal => (total - exchangeCredit).clamp(0, total);

  void setExchange(ExchangeSelection selection) {
    _exchange = selection;
    notifyListeners();
  }

  void clearExchange() {
    if (_exchange == null) return;
    _exchange = null;
    notifyListeners();
  }

  void add(CartItem item) {
    final existing = items.where((i) => i.productId == item.productId);
    if (existing.isNotEmpty) {
      existing.first.qty += 1;
    } else {
      items.add(item);
    }
    notifyListeners();
  }

  /// Sets a line's quantity, removing the line at zero.
  ///
  /// [add] is the only way the quantity ever went up, and nothing could bring
  /// it down again: a bag that read "3 ×" could only be emptied and rebuilt.
  /// Capped at [maxQty] so a stuck finger cannot order ninety phones.
  void setQty(int productId, int qty) {
    if (qty <= 0) {
      remove(productId);
      return;
    }
    final line = items.where((i) => i.productId == productId).firstOrNull;
    if (line == null || line.qty == qty) return;
    line.qty = qty.clamp(1, maxQty);
    notifyListeners();
  }

  /// A refurbished phone is a one-or-two purchase, not a bulk order; the cap
  /// is here so the stepper has a defined ceiling rather than growing forever.
  static const maxQty = 10;

  void remove(int productId) {
    items.removeWhere((i) => i.productId == productId);
    notifyListeners();
  }

  /// Puts a removed line back where it was, for the undo in the cart.
  void insert(int index, CartItem item) {
    items.insert(index.clamp(0, items.length), item);
    notifyListeners();
  }

  void clear() {
    _checkoutPayload = null;
    _checkoutKey = null;
    items.clear();
    _exchange = null;
    notifyListeners();
  }
}
