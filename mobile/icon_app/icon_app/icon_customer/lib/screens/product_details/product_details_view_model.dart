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
