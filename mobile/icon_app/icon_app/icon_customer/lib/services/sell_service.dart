import 'api_service.dart';

/// Remote endpoints for the buyback ("sell to iCON") flow.
class SellService {
  final ApiService _api;
  SellService(this._api);

  Future<List<dynamic>> fetchQuestions(int modelId) async =>
      (await _api.get('/sell/questions', {'model_id': modelId}) as List)
          .toList();

  Future<Map<String, dynamic>> calculateQuote({
    required int variantId,
    required List<int> optionIds,
  }) async => Map<String, dynamic>.from(
    await _api.post('/sell/quote', {
          'variant_id': variantId,
          'option_ids': optionIds,
        })
        as Map,
  );

  Future<Map<String, dynamic>> createSellRequest(
    Map<String, dynamic> body,
  ) async =>
      Map<String, dynamic>.from(await _api.post('/sell/requests', body) as Map);
}
