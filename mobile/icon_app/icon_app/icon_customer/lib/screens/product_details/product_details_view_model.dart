import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/shop_repository.dart';

/// Loads product details and handles variant selection, pricing, stock checks, and savings calculation.
class ProductDetailsViewModel extends ChangeNotifier {
  final int productId;
  final ShopRepository _repository;

  bool _loading = true;
  Object? _error;
  Map<String, dynamic>? _product;
  final Map<int, int> _chosen = {};
  bool _disposed = false;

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

  int get savingPct {
    final mrp = (_product?['new_price'] ?? 0) as num;
    final p = price;
    if (mrp <= 0 || mrp <= p) return 0;
    return ((1 - p / mrp) * 100).round();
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

  static void _addUrls(List<String> into, Object? raw) {
    void one(Object? item) {
      final s = item?.toString().trim();
      if (s == null || s.isEmpty || s == 'false' || s == 'null') return;
      if (!into.contains(s)) into.add(s);
    }

    if (raw is List) {
      for (final item in raw) {
        one(item);
      }
    } else {
      one(raw);
    }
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
  List<String> get galleryUrls {
    final urls = <String>[];

    final v = selectedVariant;
    if (v != null) {
      _addUrls(urls, v['image']);
      _addUrls(urls, v['images']);
    }
    if (urls.isEmpty) {
      final colour = selectedColour;
      if (colour != null) {
        _addUrls(urls, colour['image']);
        _addUrls(urls, colour['images']);
      }
    }
    if (urls.isEmpty) {
      _addUrls(urls, _product?['image']);
      _addUrls(urls, _product?['images']);
    }
    return urls;
  }

  /// Whether the photographs on screen actually belong to the chosen colour.
  ///
  /// False when the catalogue has no photograph for this colour and the page
  /// is falling back to the product's primary shot.
  bool get galleryMatchesColour {
    if (selectedColour == null) return true;
    final variantHas =
        selectedVariant != null &&
        ([
          ...?(selectedVariant!['images'] as List?),
          selectedVariant!['image'],
        ].any((e) {
          final s = e?.toString().trim();
          return s != null && s.isNotEmpty && s != 'false' && s != 'null';
        }));
    if (variantHas) return true;
    final colour = selectedColour!;
    return [...?(colour['images'] as List?), colour['image']].any((e) {
      final s = e?.toString().trim();
      return s != null && s.isNotEmpty && s != 'false' && s != 'null';
    });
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
