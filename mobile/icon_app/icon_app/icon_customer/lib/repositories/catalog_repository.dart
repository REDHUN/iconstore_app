import '../services/catalog_service.dart';

/// Repository for device brands, models, model specifications and stores.
class CatalogRepository {
  final CatalogService _service;
  CatalogRepository(this._service);

  Future<List<dynamic>> fetchBrands(String service) =>
      _service.fetchBrands(service);

  Future<List<dynamic>> fetchModels({
    required String service,
    int? brandId,
    String query = '',
  }) => _service.fetchModels(service: service, brandId: brandId, query: query);

  Future<Map<String, dynamic>> fetchModelDetail(int modelId) =>
      _service.fetchModelDetail(modelId);

  Future<List<dynamic>> fetchPopularSellModels() async {
    try {
      final home = await _service.fetchHomeSummary();
      final models = (home['sell_models'] as List?) ?? const [];
      return models.take(4).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<dynamic>> fetchStores(String service) =>
      _service.fetchStores(service);
}
