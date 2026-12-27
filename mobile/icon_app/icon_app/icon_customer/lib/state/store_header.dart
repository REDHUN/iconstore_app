import 'package:flutter/foundation.dart';

import '../repositories/shop_repository.dart';
import '../screens/shop/models/home_layout_model.dart';

/// The header of the Store page that was open last, or null for the app's own.
///
/// Marketplace and Repair have no header of their own in Odoo and wear this one,
/// so the top of the screen does not change colour when the shopper changes
/// service. The Store sets it; the bar above the other two listens.
class StoreHeader extends ValueNotifier<AppHeaderModel?> {
  StoreHeader() : super(null);

  bool _told = false;

  @override
  set value(AppHeaderModel? header) {
    _told = true;
    super.value = header;
  }

  /// The one kept on the phone from last time, for an app that opens on
  /// Marketplace: the Store has not been built then, and may not be for a while.
  /// Whatever the Store says goes before it.
  Future<void> restore(ShopRepository repository) async {
    try {
      final kept = await repository.getCachedDynamicHome();
      final header = kept?.header;
      if (_told || kept == null || header == null) return;
      final now = DateTime.now().toUtc().add(kept.serverClockOffset);
      if (header.isActiveAt(now)) value = header;
    } catch (_) {
      // The app's own look, then.
    }
  }
}
