import 'api_service.dart';

/// Remote endpoints for Marketplace listings, saved ads, threads, chat messages
/// and location lookups.
class MarketService {
  final ApiService _api;
  MarketService(this._api);

  bool get hasToken => _api.hasToken;

  Future<Map<String, dynamic>> fetchListings(
    Map<String, dynamic> query,
  ) async => Map<String, dynamic>.from(
    await _api.get('/market/listings', query) as Map,
  );

  Future<List<dynamic>> fetchSavedListings() async =>
      (await _api.get('/market/saved') as List).toList();

  Future<List<dynamic>> fetchMyListings() async =>
      (await _api.get('/market/my-listings') as List).toList();

  Future<Map<String, dynamic>> fetchProfileSummary() async =>
      Map<String, dynamic>.from(
        await _api.get('/market/profile-summary') as Map,
      );

  Future<Map<String, dynamic>> fetchListingDetail(int listingId) async =>
      Map<String, dynamic>.from(
        await _api.get('/market/listings/$listingId') as Map,
      );

  Future<Map<String, dynamic>> revealContact(int listingId) async =>
      Map<String, dynamic>.from(
        await _api.post('/market/listings/$listingId/contact') as Map,
      );

  Future<Map<String, dynamic>> updateListingStatus(
    int listingId,
    String state,
  ) async => Map<String, dynamic>.from(
    await _api.post('/market/listings/$listingId/status', {'state': state})
        as Map,
  );

  Future<Map<String, dynamic>> markListingSold(int listingId) =>
      updateListingStatus(listingId, 'sold');

  Future<Map<String, dynamic>> renewListing(int listingId) async =>
      Map<String, dynamic>.from(
        await _api.post('/market/listings/$listingId/renew') as Map,
      );

  Future<void> reportListing(int listingId, String reason) async {
    await _api.post('/market/listings/$listingId/report', {'reason': reason});
  }

  Future<Map<String, dynamic>> createListing(Map<String, dynamic> body) async =>
      Map<String, dynamic>.from(
        await _api.post('/market/listings', body) as Map,
      );

  Future<Map<String, dynamic>> updateListing(
    int listingId,
    Map<String, dynamic> body,
  ) async => Map<String, dynamic>.from(
    await _api.put('/market/listings/$listingId', body) as Map,
  );

  Future<dynamic> toggleSaved(int listingId, bool wantSaved) =>
      _api.post('/market/listings/$listingId/save', {'saved': wantSaved});

  Future<List<dynamic>> fetchSavedSearches() async =>
      (await _api.get('/market/saved-searches') as List).toList();

  Future<Map<String, dynamic>> createSavedSearch(
    Map<String, dynamic> body,
  ) async => Map<String, dynamic>.from(
    await _api.post('/market/saved-searches', body) as Map,
  );

  Future<void> deleteSavedSearch(int searchId) async {
    await _api.post('/market/saved-searches/$searchId/delete');
  }

  Future<Map<String, dynamic>> fetchThreads() async =>
      Map<String, dynamic>.from(await _api.get('/market/threads') as Map);

  Future<int> fetchUnreadCount() async {
    final res = await _api.get('/market/threads/unread');
    return (res is Map ? res['unread'] : null) as int? ?? 0;
  }

  Future<Map<String, dynamic>> fetchThread(int threadId) async =>
      Map<String, dynamic>.from(
        await _api.get('/market/threads/$threadId') as Map,
      );

  Future<Map<String, dynamic>> openOrCreateThread(int listingId) async =>
      Map<String, dynamic>.from(
        await _api.post('/market/threads', {'listing_id': listingId}) as Map,
      );

  Future<Map<String, dynamic>> sendMessage(int threadId, String body) async =>
      Map<String, dynamic>.from(
        await _api.post('/market/threads/$threadId/messages', {'body': body})
            as Map,
      );

  Future<List<dynamic>> searchPlaces(
    String query, {
    double? lat,
    double? lng,
    String? sessionToken,
  }) async =>
      (await _api.get('/market/places', {
                'q': query,
                'lat': ?lat,
                'lng': ?lng,
                'session_token': ?sessionToken,
              })
              as List)
          .toList();

  Future<Map<String, dynamic>> fetchPlaceDetails(
    String placeId, {
    String? sessionToken,
  }) async => Map<String, dynamic>.from(
    await _api.get('/market/places/$placeId', {'session_token': ?sessionToken})
        as Map,
  );

  Future<Map<String, dynamic>> reverseGeocode(double lat, double lng) async =>
      Map<String, dynamic>.from(
        await _api.get('/market/places/reverse', {'lat': lat, 'lng': lng})
            as Map,
      );
}
