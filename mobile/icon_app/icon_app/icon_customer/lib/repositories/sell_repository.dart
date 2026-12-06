import '../services/catalog_service.dart';
import '../services/sell_service.dart';

/// Repository for the sell-to-iCON buyback flow.
class SellRepository {
  final SellService _sell;
  final CatalogService _catalog;

  SellRepository(this._sell, this._catalog);

  Future<Map<String, dynamic>> fetchModelDetail(int modelId) =>
      _catalog.fetchModelDetail(modelId);

  Future<List<dynamic>> fetchQuestions(int modelId) =>
      _sell.fetchQuestions(modelId);

  Future<Map<String, dynamic>> calculateQuote({
    required int variantId,
    required List<int> optionIds,
  }) => _sell.calculateQuote(variantId: variantId, optionIds: optionIds);

  Future<Map<String, dynamic>> createSellRequest(Map<String, dynamic> body) =>
      _sell.createSellRequest(body);
}
