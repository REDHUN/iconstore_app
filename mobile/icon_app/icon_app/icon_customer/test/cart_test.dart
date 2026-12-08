import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/state/cart_state.dart';

/// The bag's own rules.
///
/// [CartState.add] was the only thing that moved a quantity, and it only ever
/// moved it up: a line that read "3 ×" could not be brought back to 1, and the
/// bin button was the only way out of it. These cover the way down, and the
/// undo the cart offers after a removal.

CartItem _phone({int id = 1, String name = 'Pixel 8', double price = 24999}) =>
    CartItem(productId: id, name: name, price: price);

void main() {
  group('a cart line', () {
    test('counts up when the same phone is added again', () {
      final cart = CartState()
        ..add(_phone())
        ..add(_phone());
      expect(
        cart.items.length,
        1,
        reason: 'the same phone is one line, not two',
      );
      expect(cart.items.single.qty, 2);
      expect(cart.count, 2);
    });

    test('counts back down', () {
      final cart = CartState()
        ..add(_phone())
        ..add(_phone())
        ..add(_phone());
      cart.setQty(1, 1);
      expect(cart.items.single.qty, 1);
      expect(cart.total, 24999);
    });

    test('is removed when its quantity reaches zero', () {
      final cart = CartState()..add(_phone());
      cart.setQty(1, 0);
      expect(cart.items, isEmpty);
    });

    test('will not climb past the cap', () {
      final cart = CartState()..add(_phone());
      cart.setQty(1, 999);
      expect(cart.items.single.qty, CartState.maxQty);
    });

    test('ignores a quantity for a phone that is not in the bag', () {
      final cart = CartState()..add(_phone(id: 1));
      cart.setQty(42, 5);
      expect(cart.items.single.qty, 1);
    });

    test('notifies once per real change, and not when nothing changed', () {
      final cart = CartState()..add(_phone());
      var notifications = 0;
      cart.addListener(() => notifications++);

      cart.setQty(1, 3);
      expect(notifications, 1);

      // Already 3 — a rebuild here would be work for nothing.
      cart.setQty(1, 3);
      expect(notifications, 1);
    });
  });

  group('undo after a removal', () {
    test('puts the line back where it was', () {
      final cart = CartState()
        ..add(_phone(id: 1, name: 'Pixel 8'))
        ..add(_phone(id: 2, name: 'iPhone 13'))
        ..add(_phone(id: 3, name: 'Galaxy S23'));

      final removed = cart.items[1];
      cart.remove(2);
      expect(cart.items.map((i) => i.name), ['Pixel 8', 'Galaxy S23']);

      cart.insert(1, removed);
      expect(
        cart.items.map((i) => i.name),
        ['Pixel 8', 'iPhone 13', 'Galaxy S23'],
        reason: 'undo restores the order, not just the item',
      );
    });

    test('keeps the quantity the line had', () {
      final cart = CartState()
        ..add(_phone())
        ..add(_phone());
      final removed = cart.items.single;
      cart.remove(1);
      cart.insert(0, removed);
      expect(cart.items.single.qty, 2);
      expect(cart.count, 2);
    });

    test('survives an index that no longer exists', () {
      // The bag can be emptied before the snackbar's five seconds are up.
      final cart = CartState()
        ..add(_phone(id: 1))
        ..add(_phone(id: 2));
      final removed = cart.items[1];
      cart.clear();
      cart.insert(1, removed);
      expect(cart.items.single.productId, 2);
    });
  });

  group('exchange credit', () {
    test('caps exchange credit at cart total and clears with cart', () {
      final cart = CartState()..add(_phone(price: 25000));
      cart.setExchange(
        const ExchangeSelection(
          variantId: 42,
          deviceName: 'iPhone 12 (128GB)',
          optionIds: [1, 2],
          quotedPrice: 15000,
        ),
      );
      expect(cart.exchangeCredit, 15000);
      expect(cart.netTotal, 10000);

      cart.setExchange(
        const ExchangeSelection(
          variantId: 43,
          deviceName: 'iPhone 15 Pro (256GB)',
          optionIds: [1, 2],
          quotedPrice: 40000,
        ),
      );
      expect(cart.exchangeCredit, 25000);
      expect(cart.netTotal, 0);

      cart.clear();
      expect(cart.exchange, isNull);
      expect(cart.exchangeCredit, 0);
    });
  });
}
