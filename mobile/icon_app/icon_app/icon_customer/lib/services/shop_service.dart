import 'api_service.dart';

/// Remote endpoints for iCON Store home, products and checkout orders.
class ShopService {
  final ApiService _api;
  ShopService(this._api);

  Future<Map<String, dynamic>> fetchHome() async =>
      Map<String, dynamic>.from(await _api.get('/shop/home') as Map);

  Future<Map<String, dynamic>> fetchProducts({
    int page = 1,
    String? query,
    String? phoneType,
    int? brandId,
    int? categoryId,
    String sort = 'featured',
  }) async => Map<String, dynamic>.from(
    await _api.get('/shop/products', {
          'page': page,
          'q': query,
          'phone_type': phoneType,
          'brand_id': brandId,
          'category_id': categoryId,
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
