import 'package:flutter/foundation.dart';

import '../../core/api.dart';
import '../../core/di/service_locator.dart';
import '../../repositories/shop_repository.dart';

/// One photograph, a larger copy of it when there is one, and whether its
/// background is transparent.
typedef ProductPhoto = ({String url, String? large, bool cutout});

/// Loads product details and handles variant selection, pricing, stock checks, and savings calculation.
class ProductDetailsViewModel extends ChangeNotifier {
  final int productId;
  final ShopRepository _repository;

  bool _loading = true;
  Object? _error;
  Map<String, dynamic>? _product;
  final Map<int, int> _chosen = {};
  bool _disposed = false;

  /// Whether the server can tell a customer that a phone is back. Null until it
  /// has been asked.
  bool? _alertsSupported;
  final Set<int> _waitingFor = {};
  bool _alertBusy = false;

  List<Map<String, dynamic>> _more = const [];

  ProductDetailsViewModel({required this.productId, ShopRepository? repository})
    : _repository = repository ?? resolve<ShopRepository>();

  bool get loading => _loading;
  Object? get error => _error;
  Map<String, dynamic>? get product => _product;
  Map<int, int> get chosen => Map.unmodifiable(_chosen);

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final p = await _repository.fetchProductDetail(productId);
      if (_disposed) return;
      _chosen.clear();
      final variants = (p['variants'] as List?) ?? const [];
      final first = variants.firstWhere(
        (v) => v['in_stock'] == true,
        orElse: () => variants.isNotEmpty ? variants.first : null,
      );
      if (first != null) {
        for (final a in (p['attributes'] as List?) ?? const []) {
          final match = ((a['values'] as List?) ?? const []).firstWhere(
            (v) =>
                ((first['value_ids'] as List?) ?? const []).contains(v['id']),
            orElse: () => null,
          );
          if (match != null) _chosen[a['id'] as int] = match['id'] as int;
        }
      }
      _product = p;
      _loadMore();
      if (variants.any((v) => v['in_stock'] != true)) checkAlerts();
    } catch (e) {
      if (_disposed) return;
      _error = e;
    } finally {
      if (!_disposed) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  /// Other phones in the same condition. Empty until they arrive, and for good
  /// if they never do: the page is complete without them.
  List<Map<String, dynamic>> get more => _more;

  Future<void> _loadMore() async {
    final type = _product?['phone_type'];
    if (type is! String || type.isEmpty) return;
    try {
      final page = await _repository.fetchProducts(phoneType: type);
      if (_disposed) return;
      _more = [
        for (final p in (page['items'] as List?) ?? const [])
          if (p is Map && p['id'] != productId) Map<String, dynamic>.from(p),
      ].take(_moreLimit).toList();
      notifyListeners();
    } catch (_) {
      // A row of suggestions is not worth an error on somebody else's page.
    }
  }

  static const _moreLimit = 10;

  /// Whether the chosen combination is sold out and the customer can ask to be
  /// told when it is back.
  bool get canAsk => _alertsSupported == true && !inStock && _variantId != null;

  /// Whether they already have.
  bool get isWaiting => _waitingFor.contains(_variantId);
  bool get alertBusy => _alertBusy;

  int? get _variantId => (selectedVariant?['product_id'] as num?)?.toInt();

  /// Asks the server which phones this customer is waiting for, and learns from
  /// the answer whether it knows the question.
  ///
  /// Asked for a guest too. A server with the endpoint tells a guest to log in;
  /// one without it says there is no such page, and then the button must go on
  /// saying "Out of stock".
  Future<void> checkAlerts() async {
    try {
      final ids = await _repository.fetchStockAlerts();
      _waitingFor
        ..clear()
        ..addAll(ids);
      _alertsSupported = true;
    } catch (e) {
      _alertsSupported = !_noSuchEndpoint(e);
    }
    if (!_disposed) notifyListeners();
  }

  /// Asks to be told about the chosen combination, or takes that back. Returns
  /// what went wrong, or null.
  Future<Object?> setAlert(bool wanted) async {
    final id = _variantId;
    if (id == null || _alertBusy) return null;
    _alertBusy = true;
    notifyListeners();
    try {
      if (wanted) {
        await _repository.createStockAlert(id);
        _waitingFor.add(id);
      } else {
        await _repository.cancelStockAlert(id);
        _waitingFor.remove(id);
      }
      return null;
    } catch (e) {
      if (_noSuchEndpoint(e)) _alertsSupported = false;
      if (e is ApiException && e.code == 'in_stock') await _refresh();
      return e;
    } finally {
      _alertBusy = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// Our own "not found" carries a code. A server that has never heard of the
  /// address sends a web page.
  static bool _noSuchEndpoint(Object e) =>
      e is ApiException && e.status == 404 && e.code != 'not_found';

  /// Fetches the phone again and keeps what the customer chose.
  Future<void> _refresh() async {
    try {
      final p = await _repository.fetchProductDetail(productId);
      if (!_disposed) _product = p;
    } catch (_) {
      // The page still shows what it had.
    }
  }

  Map<String, dynamic>? get selectedVariant {
    final variants = (_product?['variants'] as List?) ?? const [];
    for (final v in variants) {
      final ids = (v['value_ids'] as List).cast<int>();
      if (_chosen.values.every(ids.contains)) {
        return Map<String, dynamic>.from(v as Map);
      }
    }
    return null;
  }

  num get price =>
      (selectedVariant?['price'] ?? _product?['price'] ?? 0) as num;

  bool get inStock => selectedVariant?['in_stock'] == true;

  /// Whether any combination of this phone can be bought.
  bool get anyInStock => ((_product?['variants'] as List?) ?? const []).any(
    (v) => v['in_stock'] == true,
  );

  int get savingPct => savingOn(price);

  /// How far [price] is under the MRP, in per cent. The product has one MRP, so
  /// an option that costs more than it saves nothing.
  int savingOn(num price) {
    if (mrp <= 0 || mrp <= price) return 0;
    return ((1 - price / mrp) * 100).round();
  }

  bool isAvailable(int attrId, int valueId) {
    final want = {..._chosen, attrId: valueId}.values.toList();
    for (final v in (_product?['variants'] as List? ?? const [])) {
      final ids = (v['value_ids'] as List).cast<int>();
      if (v['in_stock'] == true && want.every(ids.contains)) return true;
    }
    return false;
  }

  void pickOption(int attrId, int valueId) {
    _chosen[attrId] = valueId;
    if (selectedVariant?['in_stock'] != true) {
      for (final v in (_product?['variants'] as List? ?? const [])) {
        final ids = (v['value_ids'] as List).cast<int>();
        if (v['in_stock'] == true && ids.contains(valueId)) {
          for (final a in (_product?['attributes'] as List?) ?? const []) {
            final match = ((a['values'] as List?) ?? const []).firstWhere(
              (x) => ids.contains(x['id']),
              orElse: () => null,
            );
            if (match != null) _chosen[a['id'] as int] = match['id'] as int;
          }
          break;
        }
      }
    }
    notifyListeners();
  }

  /// What the phone costs with this option and the others as they are chosen,
  /// or null when it is not sold like that.
  num? optionPrice(int attrId, int valueId) {
    final want = {..._chosen, attrId: valueId}.values.toList();
    for (final v in (_product?['variants'] as List? ?? const [])) {
      final ids = (v['value_ids'] as List).cast<int>();
      if (want.every(ids.contains)) return v['price'] as num?;
    }
    return null;
  }

  /// The MRP the saving is measured against.
  num get mrp => (_product?['new_price'] ?? 0) as num;

  /// What the shopper saves against the MRP, in rupees.
  num get saving => mrp > price ? mrp - price : 0;

  /// The attribute that names a colour, if the catalogue sent one.
  ///
  /// Matched on the values carrying a hex rather than on the attribute being
  /// called "Colour", so a catalogue that spells it "Color" or translates it
  /// still gets swatches instead of chips.
  Map<String, dynamic>? get colourAttribute {
    for (final a in (_product?['attributes'] as List? ?? const [])) {
      final values = (a['values'] as List?) ?? const [];
      if (values.any((v) => v is Map && v['color'] != null)) {
        return Map<String, dynamic>.from(a as Map);
      }
    }
    return null;
  }

  /// The colour value currently chosen.
  Map<String, dynamic>? get selectedColour {
    final attr = colourAttribute;
    if (attr == null) return null;
    final chosenId = _chosen[attr['id']];
    for (final v in (attr['values'] as List?) ?? const []) {
      if (v is Map && v['id'] == chosenId) {
        return Map<String, dynamic>.from(v);
      }
    }
    return null;
  }

  String? get selectedColourName {
    final name = selectedColour?['name']?.toString().trim();
    return (name == null || name.isEmpty) ? null : name;
  }

  /// The photographs one record carries.
  ///
  /// `gallery` says of each whether it is a cut-out. A server from before it
  /// sends `image` and `images`, and those are taken to have a background: a
  /// cut-out on a white card looks well, a white box on navy does not.
  ///
  /// `large` is the same photograph with more detail, for the stage. A server
  /// that does not send it has only the one size.
  static List<ProductPhoto> _photosOf(Map? source) {
    final photos = <ProductPhoto>[];
    String? address(Object? raw) {
      final url = raw?.toString().trim();
      if (url == null || url.isEmpty || url == 'false' || url == 'null') {
        return null;
      }
      return url;
    }

    void add(Object? raw, {Object? large, bool cutout = false}) {
      final url = address(raw);
      if (url != null && photos.every((p) => p.url != url)) {
        photos.add((url: url, large: address(large), cutout: cutout));
      }
    }

    if (source?['gallery'] case final List sent) {
      for (final g in sent) {
        if (g is Map) {
          add(g['url'], large: g['large'], cutout: g['cutout'] == true);
        }
      }
    }
    if (photos.isEmpty) {
      add(source?['image']);
      if (source?['images'] case final List sent) sent.forEach(add);
    }
    return photos;
  }

  /// The photographs to show, for the phone as it is currently configured.
  ///
  /// The order is what makes the gallery honest. A shopper who has selected
  /// Black must not be shown a white phone, so the photos attached to the
  /// chosen variant come first, then the photos attached to the chosen colour
  /// itself, and only then the product's own. The bug this fixes had the page
  /// showing the catalogue's primary shot — a white Nothing Phone — under a
  /// summary line that read "Black".
  ///
  /// [galleryMatchesColour] says which of those three it managed, so the page
  /// can decline to claim a colour the picture does not show.
  List<ProductPhoto> get gallery {
    for (final source in [selectedVariant, selectedColour, _product]) {
      final photos = _photosOf(source);
      if (photos.isNotEmpty) return photos;
    }
    return const [];
  }

  /// The photograph that stands for one colour in the row of colours, or null
  /// when nobody has attached one to it.
  ///
  /// From the first variant in that colour that has any, whatever storage is
  /// chosen: the phone looks the same in every size, and a row of pictures that
  /// reloads when somebody taps "256 GB" looks as if the colours had changed.
  /// Never the phone's own photograph, which shows some other colour.
  ProductPhoto? colourPhoto(int valueId) {
    final values = (colourAttribute?['values'] as List?) ?? const [];
    for (final source in [
      for (final v in (_product?['variants'] as List?) ?? const [])
        if (v is Map &&
            ((v['value_ids'] as List?) ?? const []).contains(valueId))
          v,
      for (final v in values)
        if (v is Map && v['id'] == valueId) v,
    ]) {
      final photos = _photosOf(source);
      if (photos.isNotEmpty) return photos.first;
    }
    return null;
  }

  /// Whether the photographs on screen actually belong to the chosen colour.
  ///
  /// False when the catalogue has no photograph for this colour and the page
  /// is falling back to the product's primary shot.
  bool get galleryMatchesColour =>
      selectedColour == null ||
      _photosOf(selectedVariant).isNotEmpty ||
      _photosOf(selectedColour).isNotEmpty;

  /// What to say under a photograph that is not of the chosen colour.
  ///
  /// The colour is named when the same photograph is attached to one. A phone
  /// that comes in a single colour gets no line: there is no other colour for
  /// the photograph to be showing.
  String? get shownIn {
    final photos = gallery;
    if (galleryMatchesColour || photos.isEmpty) return null;
    final values = ((colourAttribute?['values'] as List?) ?? const [])
        .whereType<Map>()
        .toList();
    if (values.length < 2) return null;

    bool shows(Map source) =>
        _photosOf(source).any((p) => p.url == photos.first.url);
    for (final value in values) {
      final named =
          shows(value) ||
          ((_product?['variants'] as List?) ?? const []).whereType<Map>().any(
            (v) =>
                ((v['value_ids'] as List?) ?? const []).contains(value['id']) &&
                shows(v),
          );
      if (named) return 'Shown in ${value['name']}';
    }
    return 'Shown in another colour';
  }

  List<String> get chosenNames {
    final names = <String>[];
    for (final a in (_product?['attributes'] as List? ?? const [])) {
      final v = ((a['values'] as List?) ?? const []).firstWhere(
        (v) => v['id'] == _chosen[a['id']],
        orElse: () => null,
      );
      if (v != null) names.add('${v['name']}');
    }
    return names;
  }

  String get variantName {
    final names = chosenNames;
    final base = '${_product?['name'] ?? ''}';
    return names.isEmpty ? base : '$base (${names.join(', ')})';
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
