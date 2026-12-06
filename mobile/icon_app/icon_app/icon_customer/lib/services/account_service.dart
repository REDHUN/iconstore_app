import 'api_service.dart';

/// Remote endpoints for customer notifications, stores, orders, sell requests
/// and repair bookings.
class AccountService {
  final ApiService _api;
  AccountService(this._api);

  Future<Map<String, dynamic>> fetchNotifications() async =>
      Map<String, dynamic>.from(await _api.get('/notifications') as Map);

  Future<void> markNotificationsRead() async {
    await _api.post('/notifications/read');
  }

  Future<List<dynamic>> fetchStores() async =>
      (await _api.get('/stores') as List).toList();

  Future<List<dynamic>> fetchList(String path) async =>
      (await _api.get(path) as List).toList();

  Future<Map<String, dynamic>> fetchSellRequest(int id) async =>
      Map<String, dynamic>.from(await _api.get('/sell/requests/$id') as Map);

  Future<void> cancelSellRequest(int id) =>
      _api.post('/sell/requests/$id/cancel');

  Future<Map<String, dynamic>> fetchRepairBooking(int id) async =>
      Map<String, dynamic>.from(await _api.get('/repair/bookings/$id') as Map);

  Future<void> cancelRepairBooking(int id) =>
      _api.post('/repair/bookings/$id/cancel');

  Future<Map<String, dynamic>> fetchOrder(int id) async =>
      Map<String, dynamic>.from(await _api.get('/shop/orders/$id') as Map);
}
