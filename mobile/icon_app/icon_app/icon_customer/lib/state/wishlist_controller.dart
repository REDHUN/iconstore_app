import 'package:flutter/foundation.dart';

/// Which phones are on the wishlist, held one flag per phone.
///
/// The home page used to keep this in a `Set<int>` on its view model and notify
/// the whole model when it changed. The page sits inside one listener, so a tap
/// on one heart marked the entire scroll view dirty: measured at **1,782
/// widgets rebuilt** for a change to a single icon — every section, every card,
/// every carousel.
///
/// A flag per product turns that into a rebuild of the one card the finger
/// landed on. Each flag is a [ValueNotifier] created the first time a product
/// is drawn and kept for as long as the controller lives, which is as long as
/// the screen; a notifier is a few words of memory, so one per phone the
/// shopper has scrolled past costs nothing worth counting.
///
/// Two cards showing the same phone — a carousel and Recently Viewed, say —
/// share its flag, so they still agree the instant either is tapped.
///
/// This holds no opinion about where the wishlist is *stored*. [onChanged]
/// reports every change back to the view model, which remains the thing that
/// owns the data; the controller only decides who has to be told on screen.
class WishlistController {
  final Map<int, ValueNotifier<bool>> _flags = {};

  /// Called whenever a flag is set, so the owning view model can record it.
  final void Function(int productId, bool wishlisted)? onChanged;

  WishlistController({this.onChanged});

  /// The flag for [productId], to listen to around one product card.
  ValueListenable<bool> flagFor(int productId) => _flagFor(productId);

  /// Whether [productId] is on the wishlist, without listening.
  bool contains(int productId) => _flags[productId]?.value ?? false;

  /// Sets [productId]'s flag and reports it. Rebuilds only the cards listening
  /// to that one product.
  void set(int productId, bool wishlisted) {
    _flagFor(productId).value = wishlisted;
    onChanged?.call(productId, wishlisted);
  }

  /// Replaces every flag, for a wishlist loaded from somewhere else.
  ///
  /// Flags already handed out keep their identity so the widgets holding them
  /// stay subscribed; only their values change.
  void replaceAll(Set<int> wishlisted) {
    for (final entry in _flags.entries) {
      entry.value.value = wishlisted.contains(entry.key);
    }
    for (final id in wishlisted) {
      _flagFor(id).value = true;
    }
  }

  /// Every product currently flagged.
  Set<int> get ids => {
    for (final entry in _flags.entries)
      if (entry.value.value) entry.key,
  };

  ValueNotifier<bool> _flagFor(int productId) =>
      _flags.putIfAbsent(productId, () => ValueNotifier<bool>(false));

  void dispose() {
    for (final flag in _flags.values) {
      flag.dispose();
    }
    _flags.clear();
  }
}
