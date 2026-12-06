import '../services/catalog_service.dart';
import '../services/repair_service.dart';

/// Repository for phone repair issues, device pricing and bookings.
class RepairRepository {
  final RepairService _repair;
  final CatalogService _catalog;

  RepairRepository(this._repair, this._catalog);

  Future<List<dynamic>> fetchIssues() => _repair.fetchIssues();

  Future<List<dynamic>> fetchBrands() => _catalog.fetchBrands('repair');

  Future<List<String>> fetchSeries({int? brandId}) =>
      _repair.fetchSeries(brandId: brandId);

  Future<List<dynamic>> fetchModels({
    int? brandId,
    String? series,
    String query = '',
    int? limit,
  }) => _catalog.fetchModels(
    service: 'repair',
    brandId: brandId,
    series: series,
    query: query,
    limit: limit,
  );

  Future<Map<String, dynamic>> fetchModelDetail(int modelId) =>
      _catalog.fetchModelDetail(modelId);

  Future<Map<String, dynamic>> createBooking(Map<String, dynamic> body) =>
      _repair.createBooking(body);
}
