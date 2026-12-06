import '../services/api_service.dart';
import '../services/staff_service.dart';

/// Repository for staff pickups, device inspections and repair workorders.
class StaffRepository {
  final StaffService _service;
  final ApiService _api;

  StaffRepository(this._service, this._api);

  String get serverBaseUrl => _api.baseUrl;

  Future<Map<String, dynamic>> fetchJobs({
    required String scope,
    String? date,
  }) => _service.fetchJobs(scope: scope, date: date);

  Future<Map<String, dynamic>> fetchPickup(int id) => _service.fetchPickup(id);

  Future<Map<String, dynamic>> pickupAction(
    int id,
    String action, [
    Map<String, dynamic> body = const {},
  ]) => _service.pickupAction(id, action, body);

  Future<Map<String, dynamic>> saveInspection(
    int id,
    Map<String, dynamic> body,
  ) => _service.saveInspection(id, body);

  Future<Map<String, dynamic>> fetchRepairJob(int id) =>
      _service.fetchRepairJob(id);

  Future<void> repairAction(
    int id,
    String action, [
    Map<String, dynamic> body = const {},
  ]) => _service.repairAction(id, action, body);
}
