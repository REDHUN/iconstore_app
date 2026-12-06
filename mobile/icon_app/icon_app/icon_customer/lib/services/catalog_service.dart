import 'api_service.dart';

/// Remote endpoints for shared device catalog (brands, models, stores, home).
class CatalogService {
  final ApiService _api;
  CatalogService(this._api);

  Future<List<dynamic>> fetchBrands(String service) async =>
      (await _api.get('/brands', {'service': service}) as List).toList();

  Future<List<dynamic>> fetchModels({
    required String service,
    int? brandId,
    String? series,
    String query = '',
    int? limit,
  }) async =>
      (await _api.get('/models', {
                'service': service,
                'brand_id': ?brandId,
                if (series != null && series.isNotEmpty) 'series': series,
                'q': query,
                'limit': ?limit,
              })
              as List)
          .toList();

  Future<Map<String, dynamic>> fetchModelDetail(int modelId) async =>
      Map<String, dynamic>.from(await _api.get('/models/$modelId') as Map);

  Future<Map<String, dynamic>> fetchHomeSummary() async =>
      Map<String, dynamic>.from(await _api.get('/home') as Map);

  Future<List<dynamic>> fetchStores(String service) async =>
      (await _api.get('/stores', {'service': service}) as List).toList();
}
