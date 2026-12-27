import 'api_service.dart';

/// Remote endpoints for iCON Store dynamic home, collections, products and checkout orders.
class ShopService {
  final ApiService _api;
  ShopService(this._api);

  /// The legacy home summary, scoped to the Store tab when the caller knows
  /// which one it is: its deals, brands and totals are then about the shelf
  /// the shopper is looking at rather than the whole catalogue.
  Future<Map<String, dynamic>> fetchHome({
    List<String> phoneTypes = const [],
  }) async => Map<String, dynamic>.from(
    await _api.get('/shop/home', {
          'phone_types': phoneTypes.isEmpty ? null : phoneTypes.join(','),
        })
        as Map,
  );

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

  /// The colours switched on under App Theme: `{'theme': {…}}`, or null in it.
  Future<Map<String, dynamic>> fetchAppTheme() async =>
      Map<String, dynamic>.from(await _api.get('/app/theme') as Map);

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

    /// The Store tab's conditions. Sent as one comma-separated value, which is
    /// what a GET query can carry and what the API parses.
    List<String> phoneTypes = const [],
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
          'phone_types': phoneTypes.isEmpty ? null : phoneTypes.join(','),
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

  /// The variants this customer has asked to be told about, by product id.
  Future<List<int>> fetchStockAlerts() async {
    final data = await _api.get('/shop/stock-alerts') as Map;
    return ((data['product_ids'] as List?) ?? const []).cast<int>();
  }

  /// Asks to be told when the variant [productId] is back. Asking twice is not
  /// an error.
  Future<void> createStockAlert(int productId) async {
    await _api.post('/shop/stock-alerts', {'product_id': productId});
  }

  Future<void> cancelStockAlert(int productId) async {
    await _api.post('/shop/stock-alerts/$productId/cancel');
  }

  Future<Map<String, dynamic>> placeOrder(Map<String, dynamic> payload) async =>
      Map<String, dynamic>.from(
        await _api.post('/shop/orders', payload) as Map,
      );

  /// Opens a Razorpay order on the server for [orderId] and returns what the
  /// native sheet needs to show it.
  Future<Map<String, dynamic>> createRazorpayOrder(int orderId) async =>
      Map<String, dynamic>.from(
        await _api.post('/shop/orders/$orderId/razorpay') as Map,
      );

  /// Hands the sheet's result to the server, which checks the signature
  /// before it confirms anything. Returns the order as it now stands.
  Future<Map<String, dynamic>> verifyRazorpayPayment(
    int orderId, {
    required String razorpayOrderId,
    required String paymentId,
    required String signature,
  }) async => Map<String, dynamic>.from(
    await _api.post('/shop/orders/$orderId/razorpay/verify', {
          'razorpay_order_id': razorpayOrderId,
          'razorpay_payment_id': paymentId,
          'razorpay_signature': signature,
        })
        as Map,
  );

  /// Tells the server the sheet was closed without paying, so the pending
  /// transaction is not left hanging.
  Future<Map<String, dynamic>> cancelRazorpayPayment(
    int orderId, {
    required String razorpayOrderId,
    String? reason,
  }) async => Map<String, dynamic>.from(
    await _api.post('/shop/orders/$orderId/razorpay/cancel', {
          'razorpay_order_id': razorpayOrderId,
          'reason': reason,
        })
        as Map,
  );
}
