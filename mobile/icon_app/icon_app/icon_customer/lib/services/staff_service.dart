import 'api_service.dart';

/// Remote endpoints for staff jobs, pickups and repair workorders.
class StaffService {
  final ApiService _api;
  StaffService(this._api);

  Future<Map<String, dynamic>> fetchJobs({
    required String scope,
    String? date,
  }) async => Map<String, dynamic>.from(
    await _api.get('/staff/jobs', {'scope': scope, 'date': ?date}) as Map,
  );

  Future<Map<String, dynamic>> fetchPickup(int id) async =>
      Map<String, dynamic>.from(await _api.get('/staff/pickups/$id') as Map);

  Future<Map<String, dynamic>> pickupAction(
    int id,
    String action,
    Map<String, dynamic> body,
  ) async => Map<String, dynamic>.from(
    await _api.post('/staff/pickups/$id/$action', body) as Map,
  );

  Future<Map<String, dynamic>> saveInspection(
    int id,
    Map<String, dynamic> body,
  ) async => Map<String, dynamic>.from(
    await _api.post('/staff/pickups/$id/inspection', body) as Map,
  );

  Future<Map<String, dynamic>> fetchRepairJob(int id) async =>
      Map<String, dynamic>.from(await _api.get('/staff/repairs/$id') as Map);

  Future<void> repairAction(
    int id,
    String action,
    Map<String, dynamic> body,
  ) async {
    await _api.post('/staff/repairs/$id/$action', body);
  }
}
