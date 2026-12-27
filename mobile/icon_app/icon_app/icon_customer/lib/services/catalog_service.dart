import 'api_service.dart';

/// Remote endpoints for shared device catalog (brands, models and stores).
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
    bool popular = false,
  }) async =>
      (await _api.get('/models', {
                'service': service,
                'brand_id': ?brandId,
                if (series != null && series.isNotEmpty) 'series': series,
                'q': query,
                'limit': ?limit,
                if (popular) 'popular': '1',
              })
              as List)
          .toList();

  Future<Map<String, dynamic>> fetchModelDetail(int modelId) async =>
      Map<String, dynamic>.from(await _api.get('/models/$modelId') as Map);

  Future<List<dynamic>> fetchStores(String service) async =>
      (await _api.get('/stores', {'service': service}) as List).toList();
}
