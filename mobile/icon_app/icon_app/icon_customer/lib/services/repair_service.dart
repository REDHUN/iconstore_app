import 'api_service.dart';

/// Remote endpoints for phone repair issues and bookings.
class RepairService {
  final ApiService _api;
  RepairService(this._api);

  Future<List<dynamic>> fetchIssues() async =>
      (await _api.get('/repair/issues') as List).toList();

  Future<List<String>> fetchSeries({int? brandId}) async =>
      ((await _api.get('/repair/series', {'brand_id': ?brandId})) as List)
          .map((e) => '$e')
          .toList();

  Future<Map<String, dynamic>> createBooking(Map<String, dynamic> body) async =>
      Map<String, dynamic>.from(
        await _api.post('/repair/bookings', body) as Map,
      );
}
