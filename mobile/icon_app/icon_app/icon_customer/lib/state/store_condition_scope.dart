import '../screens/shop/models/home_layout_model.dart';

/// Which phone conditions the shopper is currently browsing.
///
/// The Store has two tabs — Brand New and iCON Renewed — and they are two home
/// layouts, each scoped on the server. Search and the product listings are not
/// part of either layout: they are their own screens, opened over the top, and
/// without this they would answer from the whole catalogue. A shopper who is
/// on iCON Renewed and searches "iPhone" would be shown sealed stock, which is
/// the thing the tabs exist to keep apart.
///
/// Deliberately a plain holder rather than a [ChangeNotifier]: nothing rebuilds
/// when it changes. The Store screen sets it when the tab changes, and the next
/// search or listing reads it when it builds its request.
class StoreConditionScope {
  StoreConditionScope();

  List<String> _types = const [];

  /// The conditions in force, empty when nothing is scoped.
  List<String> get types => _types;

  /// Whether a scope is in force at all.
  bool get isScoped => _types.isNotEmpty;

  /// Records the tab the shopper moved to, by its layout key.
  void setLayout(String layoutKey) {
    setTypes(kLayoutPhoneTypes[layoutKey] ?? const []);
  }

  /// Records an explicit set of conditions, as the server reported them.
  void setTypes(List<String> types) {
    _types = List.unmodifiable([
      for (final t in types)
        if (t.trim().isNotEmpty) t.trim().toLowerCase(),
    ]);
  }

  /// Drops the scope. Used by screens reached from outside the Store, where
  /// the whole catalogue is the right answer.
  void clear() => _types = const [];
}
