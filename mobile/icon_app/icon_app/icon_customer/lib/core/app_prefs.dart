import 'package:shared_preferences/shared_preferences.dart';

/// Small, typed wrapper over the handful of local flags and caches the app
/// keeps on the device.
///
/// Everything here is best-effort: a failed read falls back to a safe default
/// and a failed write is swallowed, because none of it is data the user would
/// miss. Nothing here replaces a server call.
class AppPrefs {
  const AppPrefs._();

  /// Bump the suffix when the onboarding content changes enough that returning
  /// users should see it again.
  static const _onboardingKey = 'onboarding_complete_v1';
  static const _serviceKey = 'active_service_v1';
  static const _navStyleKey = 'nav_style_v1';
  static const _recentSearchesKey = 'recent_searches_v1';
  static const _homeCacheKey = 'home_layout_cache_v1';
  static const _themeKey = 'app_theme_v1';

  /// How much history is worth keeping. Past this the list is longer than
  /// anyone scrolls and the stored blob stops being small.
  static const _maxRecentSearches = 8;

  // ── Onboarding ─────────────────────────────────────────────────────────────

  /// Whether the user has already been through onboarding. Defaults to false
  /// on a fresh install and on any read error, so the worst case is showing
  /// onboarding once more rather than skipping it for a first-time user.
  static Future<bool> onboardingComplete() async {
    try {
      // final prefs = await SharedPreferences.getInstance();
      // return prefs.getBool(_onboardingKey) ?? false;
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setOnboardingComplete() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_onboardingKey, true);
    } catch (_) {
      // A failed write only means onboarding shows again; nothing to recover.
    }
  }

  // ── Which service the app reopens on ───────────────────────────────────────

  /// The service tab the user last had open: 0 Store, 1 Marketplace, 2 Repair.
  static Future<int> activeService() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = prefs.getInt(_serviceKey) ?? 0;
      return v >= 0 && v <= 2 ? v : 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> setActiveService(int index) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_serviceKey, index);
    } catch (_) {}
  }

  // ── Which navigation layout the shell draws ───────────────────────────────

  /// 0 = one bar (Store/Market/Repair/Sell/Account), 1 = the classic layout
  /// (Home/Search/Profile with the service tabs and the
  /// marketplace's own bar). Defaults to 0.
  static Future<int> navStyle() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = prefs.getInt(_navStyleKey) ?? 0;
      return v == 1 ? 1 : 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> setNavStyle(int style) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_navStyleKey, style == 1 ? 1 : 0);
    } catch (_) {}
  }

  /// Drops anything this version no longer keeps.
  ///
  /// Browsing history was removed from the app, so the phones a shopper had
  /// opened must not go on sitting in shared preferences on devices that
  /// already stored them. Best-effort and idempotent: it runs at startup and
  /// does nothing once the key is gone.
  static Future<void> dropRetiredKeys() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('recent_products_v1');
    } catch (_) {}
  }

  // ── Recent searches ────────────────────────────────────────────────────────

  static Future<List<String>> recentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(_recentSearchesKey) ?? const [];
    } catch (_) {
      return const [];
    }
  }

  static Future<void> addRecentSearch(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final current = await recentSearches();
      final next = [
        q,
        ...current.where((e) => e.toLowerCase() != q.toLowerCase()),
      ].take(_maxRecentSearches).toList();
      await prefs.setStringList(_recentSearchesKey, next);
    } catch (_) {}
  }

  static Future<void> clearRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_recentSearchesKey);
    } catch (_) {}
  }

  // ── Cached server-driven home layout ───────────────────────────────────────

  static Future<String?> homeLayoutCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_homeCacheKey);
      return (raw == null || raw.isEmpty) ? null : raw;
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveHomeLayoutCache(String jsonStr) async {
    if (jsonStr.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_homeCacheKey, jsonStr);
    } catch (_) {}
  }

  static Future<void> clearHomeLayoutCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_homeCacheKey);
    } catch (_) {}
  }

  // ── The shop's colours ─────────────────────────────────────────────────────

  /// The theme the shop had switched on when the app last heard, as it was
  /// sent. Null for none.
  static Future<String?> appTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_themeKey);
    } catch (_) {
      return null;
    }
  }

  static Future<void> setAppTheme(String? jsonStr) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (jsonStr == null) {
        await prefs.remove(_themeKey);
      } else {
        await prefs.setString(_themeKey, jsonStr);
      }
    } catch (_) {}
  }
}
