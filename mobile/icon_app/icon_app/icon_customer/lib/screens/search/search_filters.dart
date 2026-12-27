import '../../core/format.dart';
import '../../core/product_price.dart';

/// The facets a search result can be narrowed by.
///
/// Every one of these is a field the product payload already carries, and the
/// narrowing happens over the results in hand. `/shop/products` takes a brand
/// and a price range but has no parameter for storage or cosmetic grade, so a
/// server-side filter would have to be built on the backend first; faceting
/// what was fetched gives the shopper all five groups today without anything
/// here pretending to be a query the API understands.
enum SearchFacet {
  condition('Condition'),
  brand('Brand'),
  budget('Budget'),
  storage('Storage'),
  grade('Cosmetic grade');

  const SearchFacet(this.label);

  final String label;
}

/// A price band. Bands are fixed round numbers rather than computed from the
/// result set: a band whose edge moved with every search would relabel itself
/// under the shopper's finger.
class BudgetBand {
  final String label;
  final num? min;
  final num? max;

  const BudgetBand(this.label, {this.min, this.max});

  bool contains(num price) =>
      (min == null || price >= min!) && (max == null || price < max!);

  static List<BudgetBand> get all => [
    BudgetBand('Under ${inr(10000)}', max: 10000),
    BudgetBand('Under ${inr(15000)}', max: 15000),
    BudgetBand('Under ${inr(20000)}', max: 20000),
    BudgetBand('Under ${inr(30000)}', max: 30000),
    BudgetBand('Under ${inr(50000)}', max: 50000),
    BudgetBand('${inr(50000)} and above', min: 50000),
  ];
}

/// One option in a facet, with how many phones carry it.
class FacetOption {
  final String value;
  final int count;

  const FacetOption(this.value, this.count);
}

/// What the shopper has chosen, per facet.
class SearchFilters {
  final Map<SearchFacet, Set<String>> _selected;

  const SearchFilters._(this._selected);

  const SearchFilters.empty() : _selected = const {};

  Set<String> of(SearchFacet facet) => _selected[facet] ?? const {};

  bool isOn(SearchFacet facet, String value) => of(facet).contains(value);

  /// How many individual choices are on. The count the filter button and the
  /// sheet's footer both show, so they can never disagree.
  int get activeCount =>
      _selected.values.fold(0, (sum, values) => sum + values.length);

  bool get isEmpty => activeCount == 0;

  /// Every active choice as a removable chip, in facet order.
  List<({SearchFacet facet, String value})> get chips => [
    for (final facet in SearchFacet.values)
      for (final value in of(facet)) (facet: facet, value: value),
  ];

  SearchFilters toggle(SearchFacet facet, String value) {
    final next = {
      for (final entry in _selected.entries) entry.key: {...entry.value},
    };
    final values = next.putIfAbsent(facet, () => <String>{});
    if (!values.add(value)) values.remove(value);
    if (values.isEmpty) next.remove(facet);
    return SearchFilters._(next);
  }

  SearchFilters clearFacet(SearchFacet facet) {
    final next = {
      for (final entry in _selected.entries)
        if (entry.key != facet) entry.key: {...entry.value},
    };
    return SearchFilters._(next);
  }

  SearchFilters get cleared => const SearchFilters.empty();

  /// Whether one phone survives the filters.
  ///
  /// Within a facet the choices are an OR — "Apple or Samsung" — and across
  /// facets they are an AND. Anything else and picking a second brand would
  /// return nothing, which is not what a shopper means by ticking two boxes.
  bool admits(Map<String, dynamic> product) {
    for (final facet in SearchFacet.values) {
      final chosen = of(facet);
      if (chosen.isEmpty) continue;
      if (facet == SearchFacet.budget) {
        final price = priceOf(product);
        final bands = BudgetBand.all.where((b) => chosen.contains(b.label));
        if (!bands.any((b) => b.contains(price))) return false;
      } else {
        final value = valueOf(product, facet);
        if (value == null || !chosen.contains(value)) return false;
      }
    }
    return true;
  }

  /// What the shopper pays, so that a budget picks the phones whose cards show
  /// a price inside it.
  static num priceOf(Map<String, dynamic> p) => sellingPriceOf(p);

  /// The value a product carries for a facet, or null when it carries none.
  static String? valueOf(Map<String, dynamic> p, SearchFacet facet) {
    final raw = switch (facet) {
      SearchFacet.condition => p['phone_type_label'] ?? p['condition_label'],
      SearchFacet.brand => p['brand'],
      SearchFacet.storage => p['storage'],
      SearchFacet.grade => p['grade'],
      SearchFacet.budget => null,
    };
    if (raw == null) return null;
    final s = '$raw'.trim();
    return (s.isEmpty || s == 'null' || s == 'false') ? null : s;
  }

  /// The options to offer for a facet, counted over [products].
  ///
  /// Counted before this facet's own choices are applied, so ticking "Apple"
  /// does not make every other brand read "0" and look broken — but after the
  /// other facets', so the numbers mean what is actually reachable.
  List<FacetOption> optionsFor(
    SearchFacet facet,
    List<Map<String, dynamic>> products,
  ) {
    final base = clearFacet(facet);
    final pool = products.where(base.admits);

    if (facet == SearchFacet.budget) {
      final prices = pool.map(priceOf).toList();
      return [
        for (final band in BudgetBand.all)
          if (prices.where(band.contains).length case final n when n > 0)
            FacetOption(band.label, n),
      ];
    }

    final counts = <String, int>{};
    for (final p in pool) {
      final v = valueOf(p, facet);
      if (v != null) counts[v] = (counts[v] ?? 0) + 1;
    }
    final entries = counts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });
    return [for (final e in entries) FacetOption(e.key, e.value)];
  }
}
