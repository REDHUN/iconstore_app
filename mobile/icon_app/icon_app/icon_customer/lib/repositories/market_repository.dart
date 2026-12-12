import '../core/location.dart';
import '../services/device_location_service.dart';
import '../services/market_service.dart';
import '../services/preferences_service.dart';

/// Repository for Marketplace listings, saved ads, threads/chats and location
/// lookups.
class MarketRepository {
  final MarketService _service;
  final PreferencesService _prefs;
  final DeviceLocationService _location;

  MarketRepository(this._service, this._prefs, this._location);

  bool get hasAuthToken => _service.hasToken;

  Future<({Map<String, dynamic>? place, double? radiusKm})> loadScope() =>
      _prefs.marketScope();

  Future<void> saveScope(Map<String, dynamic>? placeJson, double radiusKm) =>
      _prefs.saveMarketScope(placeJson, radiusKm);

  Future<LocationResult> readCurrentCoordinates({
    bool requestPermission = true,
  }) => _location.current(requestPermission: requestPermission);

  Future<bool> hasLocationPermission() => _location.hasPermission();

  Future<void> openLocationSettings() => _location.openSettings();

  Future<Map<String, dynamic>> fetchListings(Map<String, dynamic> query) =>
      _service.fetchListings(query);

  Future<List<dynamic>> fetchSavedListings() => _service.fetchSavedListings();

  Future<List<dynamic>> fetchMyListings() => _service.fetchMyListings();

  Future<Map<String, dynamic>> fetchProfileSummary() =>
      _service.fetchProfileSummary();

  Future<Map<String, dynamic>> fetchListingDetail(int listingId) =>
      _service.fetchListingDetail(listingId);

  Future<Map<String, dynamic>> revealContact(int listingId) =>
      _service.revealContact(listingId);

  Future<Map<String, dynamic>> updateListingStatus(
    int listingId,
    String state,
  ) => _service.updateListingStatus(listingId, state);

  Future<Map<String, dynamic>> markListingSold(int listingId) =>
      _service.markListingSold(listingId);

  Future<Map<String, dynamic>> renewListing(int listingId) =>
      _service.renewListing(listingId);

  Future<void> reportListing(int listingId, String reason) =>
      _service.reportListing(listingId, reason);

  Future<Map<String, dynamic>> saveListing({
    int? listingId,
    required Map<String, dynamic> body,
  }) => listingId != null
      ? _service.updateListing(listingId, body)
      : _service.createListing(body);

  Future<bool> toggleSaved(int listingId, bool wantSaved) async {
    final res = await _service.toggleSaved(listingId, wantSaved);
    return res is Map && res['is_saved'] == true;
  }

  Future<List<dynamic>> fetchSavedSearches() => _service.fetchSavedSearches();

  Future<Map<String, dynamic>> createSavedSearch(Map<String, dynamic> body) =>
      _service.createSavedSearch(body);

  Future<void> deleteSavedSearch(int searchId) =>
      _service.deleteSavedSearch(searchId);

  Future<Map<String, dynamic>> fetchThreads() => _service.fetchThreads();

  Future<int> fetchUnreadCount() => _service.fetchUnreadCount();

  Future<Map<String, dynamic>> fetchThread(int threadId) =>
      _service.fetchThread(threadId);

  Future<Map<String, dynamic>> openOrCreateThread(int listingId) =>
      _service.openOrCreateThread(listingId);

  Future<Map<String, dynamic>> sendMessage(int threadId, String body) =>
      _service.sendMessage(threadId, body);

  Future<List<dynamic>> searchPlaces(
    String query, {
    double? lat,
    double? lng,
    String? sessionToken,
  }) => _service.searchPlaces(
    query,
    lat: lat,
    lng: lng,
    sessionToken: sessionToken,
  );

  Future<Map<String, dynamic>> fetchPlaceDetails(
    String placeId, {
    String? sessionToken,
  }) => _service.fetchPlaceDetails(placeId, sessionToken: sessionToken);

  Future<Map<String, dynamic>> reverseGeocode(double lat, double lng) =>
      _service.reverseGeocode(lat, lng);
}
