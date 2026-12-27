import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../state/store_condition_scope.dart';
import '../../state/store_header.dart';
import '../../repositories/shop_repository.dart';
import 'models/home_layout_model.dart';

/// Loads Store home content via Server-Driven UI (`/api/v1/home`) with local
/// cache-first rendering, version checking, background refresh, and backward-
/// compatible `/api/v1/shop/home` fallback.
class ShopViewModel extends ChangeNotifier {
  static const layoutKeys = ['store_home', 'store_home_renewed'];

  final ShopRepository _repository;

  final Map<String, HomeLayoutResponse> _layoutsByKey = {};
  int _conditionTabIndex = 0;
  HomeLayoutResponse? _layout;
  Map<String, dynamic>? _home;
  bool _loading = true;
  bool _fromCache = false;
  Object? _error;
  List<dynamic> _newArrivals = const [];
  String? _selectedBrand;
  int _entranceKey = 0;
  bool _disposed = false;

  /// What the masthead wears now. Not simply the layout's: while the other tab
  /// is loading there is no layout, and going back to navy for that moment would
  /// be a flash between two headers.
  AppHeaderModel? _header = resolve<StoreHeader>().value;
  Duration _clock = Duration.zero;

  /// What the server sent for a page that has never been published. There is
  /// nothing on it to draw, but the header is for that page too.
  HomeLayoutResponse? _unpublished;
  Timer? _headerWatch;

  ShopViewModel({ShopRepository? repository})
    : _repository = repository ?? resolve<ShopRepository>() {
    _publishScope();
  }

  /// Tells the rest of the app which conditions the shopper is browsing.
  ///
  /// Search and the product listings are their own screens, opened over the
  /// Store rather than inside it, so they cannot read this model. They read
  /// the scope instead, and it is set here because this is the only thing
  /// that knows which tab is open.
  void _publishScope() {
    resolve<StoreConditionScope>().setTypes(phoneTypeScope.toList());
  }

  /// The header to draw, or null for the app's own look.
  AppHeaderModel? get header => _header;

  /// Every change to the page passes through here, so what the masthead wears
  /// and what the bar over Marketplace wears can never be two answers.
  @override
  void notifyListeners() {
    _followHeader();
    super.notifyListeners();
  }

  void _followHeader() {
    final layout = _layout ?? _unpublished;
    // Nothing is known yet: keep what is there.
    if (layout == null && _home == null) return;
    if (layout != null) _clock = layout.serverClockOffset;
    final header = layout?.header;
    // A header kept on the phone must not outlive its last day, and with no
    // internet nobody else can say that it is over.
    final running =
        header?.isActiveAt(DateTime.now().toUtc().add(_clock)) ?? false;
    _header = running ? header : null;
    resolve<StoreHeader>().value = _header;
  }

  /// Looks again at the header, now and every few minutes while the app is in
  /// front: whether it is over, and whether another has been switched on.
  void watchHeader() {
    if (_disposed) return;
    final before = _header;
    _followHeader();
    if (!identical(before, _header)) notifyListeners();
    _watchLater();
  }

  /// Stops asking, with the app in the background.
  void restHeader() => _headerWatch?.cancel();

  void _watchLater() {
    _headerWatch?.cancel();
    if (_disposed) return;
    final ttl = _layout?.cacheTtl ?? 0;
    var wait = Duration(seconds: ttl > 0 ? ttl : HomeLayoutResponse.usualTtl);
    final end = _header?.dateEnd;
    if (end != null) {
      final left = end.difference(DateTime.now().toUtc().add(_clock));
      // A second past it, when it is certainly over.
      final over = left + const Duration(milliseconds: _afterEnd);
      if (over < wait) wait = over;
    }
    _headerWatch = Timer(wait.isNegative ? Duration.zero : wait, () {
      unawaited(_layout == null ? _refreshUnpublished() : refreshIfNeeded());
      watchHeader();
    });
  }

  /// [refreshIfNeeded] for a page that has never been published: loads it again
  /// only if there is something new, because loading replays its entrance.
  Future<void> _refreshUnpublished() async {
    final current = _unpublished;
    if (_disposed || _loading || current == null) return;
    try {
      final meta = await _repository.fetchHomeVersion(
        platform: _currentPlatform(),
        layoutKey: layoutKey,
      );
      if (_disposed || !identical(current, _unpublished)) return;
      if ((meta['layout_version'] as num?)?.toInt() != current.layoutVersion ||
          '${meta['header_revision'] ?? ''}' != current.headerRevision) {
        await load(forceRefresh: true);
      }
    } catch (_) {
      // Silent, as in [refreshIfNeeded].
    }
  }

  static const _afterEnd = 1000;

  int get conditionTabIndex => _conditionTabIndex;
  String get layoutKey => layoutKeys[_conditionTabIndex];

  /// The phone conditions the tab the shopper is on may show.
  ///
  /// The dynamic layout is already scoped by the server and again when it is
  /// parsed; this is the same rule for the legacy `/shop/home` fallback and
  /// for New Arrivals, which come from endpoints that know nothing about the
  /// tab. Without it the Renewed tab's fallback is a shelf of sealed phones.
  Set<String> get phoneTypeScope => (_layout?.phoneTypes.isNotEmpty ?? false)
      ? _layout!.phoneTypes.toSet()
      : (kLayoutPhoneTypes[layoutKey] ?? const <String>[]).toSet();

  /// Keeps only what belongs on this tab. Rows with no `phone_type` are kept:
  /// an older backend that does not send one would otherwise empty the page.
  List<dynamic> _scoped(List<dynamic> rows) {
    final scope = phoneTypeScope;
    if (scope.isEmpty) return rows;
    return [
      for (final row in rows)
        if (row is! Map)
          row
        else if (row['phone_type'] == null ||
            scope.contains('${row['phone_type']}'.trim().toLowerCase()))
          row,
    ];
  }

  HomeLayoutResponse? get layout => _layout;
  Map<String, dynamic>? get home => _home;
  bool get loading => _loading;
  bool get fromCache => _fromCache;
  Object? get error => _error;
  bool get hasDynamicLayout => _layout != null && _layout!.sections.isNotEmpty;
  bool get hasContent => hasDynamicLayout || _home != null;
  Duration get serverClockOffset => _layout?.serverClockOffset ?? Duration.zero;
  List<dynamic> get newArrivals => _scoped(_newArrivals);
  String? get selectedBrand => _selectedBrand;
  int get entranceKey => _entranceKey;

  List<dynamic> get banners => (_home?['banners'] ?? const []) as List;
  List<dynamic> get brands => (_home?['brands'] ?? const []) as List;
  List<dynamic> get newPhones =>
      _scoped((_home?['new_phones'] ?? const []) as List);
  List<dynamic> get refurbishedPhones =>
      _scoped((_home?['refurbished_phones'] ?? const []) as List);
  List<dynamic> get usps => (_home?['usps'] ?? const []) as List;

  /// Categories not colliding with brand chip names (for legacy `/shop/home`).
  List<dynamic> get categories {
    final cats = (_home?['categories'] ?? const []) as List;
    if (brands.isEmpty) return cats;
    final brandNames = {
      for (final b in brands) '${(b as Map)['name']}'.trim().toLowerCase(),
    };
    return [
      for (final c in cats)
        if (!brandNames.contains('${(c as Map)['name']}'.trim().toLowerCase()))
          c,
    ];
  }

  List<dynamic> get filteredDeals {
    final allDeals = _scoped((_home?['deals'] ?? const []) as List);
    if (_selectedBrand == null) return allDeals;
    return allDeals
        .where((e) => '${(e as Map)['brand']}' == _selectedBrand)
        .toList();
  }

  num get dealCount {
    // Once the tab scopes the list, the server's own total is for a shelf the
    // shopper is not looking at.
    if (_selectedBrand == null && phoneTypeScope.isEmpty) {
      return (_home?['total'] ?? 0) as num;
    }
    return filteredDeals.length;
  }

  int? brandIdFor(String? name) {
    if (name == null) return null;
    for (final b in brands) {
      if ('${(b as Map)['name']}' == name) return b['id'] as int?;
    }
    return null;
  }

  static String _currentPlatform() {
    if (kIsWeb) return 'web';
    try {
      if (Platform.isAndroid) return 'android';
      if (Platform.isIOS) return 'ios';
    } catch (_) {}
    return 'all';
  }

  Future<void> selectConditionTab(int index) async {
    final next = index.clamp(0, layoutKeys.length - 1);
    if (next == _conditionTabIndex) return;
    _conditionTabIndex = next;
    _unpublished = null;
    final cached = _layoutsByKey[layoutKey];
    // The page first: the scope is read from it, and with the page of the tab
    // just left still here, Brand New would go on listing renewed phones.
    _layout = cached;
    _publishScope();
    if (cached != null) {
      _fromCache = false;
      _error = null;
      _loading = false;
      _entranceKey++;
      notifyListeners();
      await refreshIfNeeded();
      return;
    }
    _home = null;
    _error = null;
    await load(forceRefresh: true);
  }

  Future<void> load({bool forceRefresh = false}) async {
    if (_loading && hasContent && !forceRefresh) return;
    final targetKey = layoutKey;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      // 1. Fire the cache read and the live SDUI fetch in parallel. The
      //    cache attaches via .then so unmocked SharedPreferences or a slow
      //    disk read never blocks the network fetch.
      if (targetKey == 'store_home' && _layout == null && _home == null) {
        _repository.getCachedDynamicHome().then((cached) {
          if (_disposed ||
              layoutKey != targetKey ||
              _layout != null ||
              _home != null) {
            return;
          }
          if (cached != null && cached.sections.isNotEmpty) {
            _layoutsByKey[targetKey] = cached;
            _layout = cached;
            _fromCache = true;
            _entranceKey++;
            notifyListeners();
          }
        });
      }

      // 2. Fetch live published server-driven configuration.
      var dynamicSucceeded = false;
      try {
        final remote = await _repository.fetchDynamicHome(
          platform: _currentPlatform(),
          appVersion: '1.0.0',
          layoutKey: targetKey,
        );
        if (_disposed || layoutKey != targetKey) return;
        final versionChanged =
            _layout == null ||
            _layout!.layoutVersion != remote.layoutVersion ||
            _layout!.sections.length != remote.sections.length;
        _layoutsByKey[targetKey] = remote;
        _layout = remote;
        _unpublished = null;
        _publishScope();
        _fromCache = false;
        _error = null;
        if (versionChanged) _entranceKey++;
        dynamicSucceeded = true;
      } catch (dynamicErr) {
        if (_disposed || layoutKey != targetKey) return;
        if (dynamicErr is EmptyHomeLayout) _unpublished = dynamicErr.layout;
        // 3. Fall back to legacy `/shop/home` when backend doesn't serve `/home`
        //    or when no cache exists yet. Never replace a valid cache with failure.
        if (_layout == null) {
          try {
            final homeFuture = _repository.fetchHome(
              phoneTypes: phoneTypeScope.toList(),
            );
            final arrivalsFuture = _repository
                .fetchProducts(
                  page: 1,
                  sort: 'newest',
                  phoneTypes: phoneTypeScope.toList(),
                )
                .then((d) => (d['items'] ?? const []) as List)
                .catchError((_) => const <dynamic>[]);
            final data = await homeFuture;
            if (_disposed) return;
            _home = data;
            _error = null;
            _entranceKey++;
            notifyListeners();
            final arrivals = await arrivalsFuture;
            if (_disposed) return;
            _newArrivals = arrivals;
          } catch (legacyErr) {
            if (_disposed) return;
            _error = legacyErr;
          }
        } else {
          // Keep showing cached layout safely while offline/failing.
          _fromCache = true;
          if (kDebugMode) {
            debugPrint('Home refresh skipped (using cache): $dynamicErr');
          }
        }
      }

      if (dynamicSucceeded && _home != null) {
        _home = null;
      }
    } finally {
      if (!_disposed) {
        _loading = false;
        notifyListeners();
        _watchLater();
      }
    }
  }

  /// Checks whether the cached layout expired or a newer published version exists.
  Future<void> refreshIfNeeded() async {
    if (_disposed || _loading) return;
    final current = _layout;
    if (current == null) {
      await load();
      return;
    }
    if (!current.isExpiredAt(DateTime.now().toUtc())) return;
    try {
      final meta = await _repository.fetchHomeVersion(
        platform: _currentPlatform(),
        layoutKey: layoutKey,
      );
      if (_disposed) return;
      final remoteVersion = (meta['layout_version'] as num?)?.toInt();
      // The header is changed without publishing the page, so the page's own
      // version says nothing about it.
      final remoteHeaderRev = '${meta['header_revision'] ?? ''}';
      if (remoteVersion == null ||
          remoteVersion != current.layoutVersion ||
          remoteHeaderRev != current.headerRevision) {
        await load(forceRefresh: true);
      }
    } catch (_) {
      // Background refresh failures stay silent while valid cache is displayed.
    }
  }

  void selectBrand(String? brand) {
    if (_selectedBrand == brand) return;
    _selectedBrand = brand;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _headerWatch?.cancel();
    super.dispose();
  }
}
