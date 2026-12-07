import 'api_service.dart';

/// Remote endpoints for iCON Store dynamic home, collections, products and checkout orders.
class ShopService {
  final ApiService _api;
  ShopService(this._api);

  Future<Map<String, dynamic>> fetchHome() async =>
      Map<String, dynamic>.from(await _api.get('/shop/home') as Map);

  Future<Map<String, dynamic>> fetchDynamicHome({
    String? platform,
    String? appVersion,
    String layoutKey = 'store_home',
  }) async => Map<String, dynamic>.from(
    await _api.get('/home', {
          'platform': platform,
          'app_version': appVersion,
          'layout_key': layoutKey,
        })
        as Map,
  );

  Future<Map<String, dynamic>> fetchHomeVersion({
    String? platform,
    String layoutKey = 'store_home',
  }) async => Map<String, dynamic>.from(
    await _api.get('/home/version', {
          'platform': platform,
          'layout_key': layoutKey,
        })
        as Map,
  );

  Future<Map<String, dynamic>> fetchCollectionProducts(
    int collectionId, {
    int page = 1,
    int limit = 20,
    String? phoneType,
    int? brandId,
    double? minPrice,
    double? maxPrice,
    String? sort,
  }) async => Map<String, dynamic>.from(
    await _api.get('/collections/$collectionId/products', {
          'page': page,
          'limit': limit,
          'phone_type': phoneType,
          'brand_id': brandId,
          'min_price': minPrice?.toInt(),
          'max_price': maxPrice?.toInt(),
          'sort': sort,
        })
        as Map,
  );

  Future<Map<String, dynamic>> fetchSectionProducts(
    int sectionId, {
    int page = 1,
    int limit = 20,
  }) async => Map<String, dynamic>.from(
    await _api.get('/home/sections/$sectionId/products', {
          'page': page,
          'limit': limit,
        })
        as Map,
  );

  Future<Map<String, dynamic>> fetchProducts({
    int page = 1,
    String? query,
    String? phoneType,
    int? brandId,
    int? categoryId,
    int? collectionId,
    double? minPrice,
    double? maxPrice,
    String sort = 'featured',
  }) async => Map<String, dynamic>.from(
    await _api.get('/shop/products', {
          'page': page,
          'q': query,
          'phone_type': phoneType,
          'brand_id': brandId,
          'category_id': categoryId,
          'collection_id': collectionId,
          'min_price': minPrice?.toInt(),
          'max_price': maxPrice?.toInt(),
          'sort': sort,
        })
        as Map,
  );

  Future<Map<String, dynamic>> fetchProductDetail(int productId) async =>
      Map<String, dynamic>.from(
        await _api.get('/shop/products/$productId') as Map,
      );

  Future<Map<String, dynamic>> placeOrder(Map<String, dynamic> payload) async =>
      Map<String, dynamic>.from(
        await _api.post('/shop/orders', payload) as Map,
      );
}
