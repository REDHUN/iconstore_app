/// What a phone sells for, out of a product as the server sends it.
///
/// The two fields are easy to read the wrong way round. `price` is the
/// catalogue's sales price, what the shopper pays. `new_price` is "Price When
/// New", what the same phone cost in its box, and it is there only to be struck
/// through. Reading `new_price` first put the MRP on every card, and ₹0 on a
/// phone that has none.
num sellingPriceOf(Map<String, dynamic> product) => _num(product['price']);

/// The MRP to strike through, or null when there is nothing to strike.
///
/// Staff may leave it empty, which arrives as 0, and a phone may cost as much
/// as it did new. Neither is a saving.
num? mrpOf(Map<String, dynamic> product) {
  final mrp = _num(product['new_price'] ?? product['was_price']);
  final price = sellingPriceOf(product);
  return price > 0 && mrp > price ? mrp : null;
}

num _num(Object? raw) => raw is num ? raw : (num.tryParse('$raw') ?? 0);
