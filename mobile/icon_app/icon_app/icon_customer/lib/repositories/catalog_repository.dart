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
      return await _service.fetchModels(
        service: 'sell',
        popular: true,
        limit: 4,
      );
    } catch (_) {
      return const [];
    }
  }

  Future<List<dynamic>> fetchStores(String service) =>
      _service.fetchStores(service);
}
