import '../services/account_service.dart';
import '../services/api_service.dart';

/// Repository for customer account data: notifications, stores, orders,
/// sell requests and repair bookings.
class AccountRepository {
  final AccountService _service;
  final ApiService _api;

  AccountRepository(this._service, this._api);

  String get serverBaseUrl => _api.baseUrl;

  Future<void> updateServerBaseUrl(String url) => _api.setBaseUrl(url);

  Future<Map<String, dynamic>> fetchNotifications() async {
    final data = await _service.fetchNotifications();
    _service.markNotificationsRead().catchError((_) {});
    return data;
  }

  Future<List<dynamic>> fetchStores() => _service.fetchStores();

  Future<List<dynamic>> fetchSellRequests() =>
      _service.fetchList('/sell/requests');

  Future<List<dynamic>> fetchRepairs() =>
      _service.fetchList('/repair/bookings');

  Future<List<dynamic>> fetchOrders() => _service.fetchList('/shop/orders');

  Future<Map<String, dynamic>> fetchSellRequest(int id) =>
      _service.fetchSellRequest(id);

  Future<void> cancelSellRequest(int id) => _service.cancelSellRequest(id);

  Future<Map<String, dynamic>> fetchRepairBooking(int id) =>
      _service.fetchRepairBooking(id);

  Future<void> cancelRepairBooking(int id) => _service.cancelRepairBooking(id);

  Future<Map<String, dynamic>> fetchOrder(int id) => _service.fetchOrder(id);
}
