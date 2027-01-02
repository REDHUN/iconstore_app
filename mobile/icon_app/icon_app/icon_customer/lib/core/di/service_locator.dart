import 'package:get_it/get_it.dart';

import '../../repositories/account_repository.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/catalog_repository.dart';
import '../../repositories/market_repository.dart';
import '../../repositories/payment_repository.dart';
import '../../repositories/repair_repository.dart';
import '../../repositories/sell_repository.dart';
import '../../repositories/shop_repository.dart';
import '../../repositories/staff_repository.dart';
import '../../services/account_service.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../services/catalog_service.dart';
import '../../services/device_location_service.dart';
import '../../services/google_login.dart';
import '../../services/market_service.dart';
import '../../services/preferences_service.dart';
import '../../services/push_notification_service.dart';
import '../../services/razorpay_checkout.dart';
import '../../services/repair_service.dart';
import '../../services/sell_service.dart';
import '../../services/shop_service.dart';
import '../../services/staff_service.dart';
import '../../state/auth_state.dart';
import '../../state/cart_state.dart';
import '../../state/market_state.dart';
import '../../state/store_condition_scope.dart';
import '../../state/store_header.dart';
import '../../state/store_theme.dart';

/// Central GetIt dependency container.
final GetIt sl = GetIt.instance;

/// Registers all services, repositories and app-wide state singletons.
///
/// Safe to call more than once (idempotent) so tests that mount screens
/// directly without invoking `main()` still resolve dependencies cleanly.
void setupDependencies() {
  if (sl.isRegistered<ApiService>()) return;

  // ── Core Services ──────────────────────────────────────────────────────────
  sl.registerLazySingleton<ApiService>(() => ApiService());
  sl.registerLazySingleton<PreferencesService>(() => PreferencesService());
  sl.registerLazySingleton<DeviceLocationService>(
    () => DeviceLocationService(),
  );

  // ── Domain Services ────────────────────────────────────────────────────────
  sl.registerLazySingleton<AuthService>(() => AuthService(sl<ApiService>()));
  sl.registerLazySingleton<PushNotificationService>(
    () => PushNotificationService(sl<AuthService>(), sl<ApiService>()),
  );
  sl.registerLazySingleton<GoogleLogin>(() => GoogleLogin());
  sl.registerLazySingleton<AccountService>(
    () => AccountService(sl<ApiService>()),
  );
  sl.registerLazySingleton<ShopService>(() => ShopService(sl<ApiService>()));
  sl.registerLazySingleton<RazorpayCheckout>(() => const RazorpayCheckout());
  sl.registerLazySingleton<MarketService>(
    () => MarketService(sl<ApiService>()),
  );
  sl.registerLazySingleton<CatalogService>(
    () => CatalogService(sl<ApiService>()),
  );
  sl.registerLazySingleton<RepairService>(
    () => RepairService(sl<ApiService>()),
  );
  sl.registerLazySingleton<SellService>(() => SellService(sl<ApiService>()));
  sl.registerLazySingleton<StaffService>(() => StaffService(sl<ApiService>()));

  // ── Repositories ───────────────────────────────────────────────────────────
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepository(
      sl<AuthService>(),
      sl<ApiService>(),
      sl<PreferencesService>(),
      sl<PushNotificationService>(),
      sl<GoogleLogin>(),
    ),
  );
  sl.registerLazySingleton<AccountRepository>(
    () => AccountRepository(sl<AccountService>(), sl<ApiService>()),
  );
  sl.registerLazySingleton<ShopRepository>(
    () => ShopRepository(sl<ShopService>(), sl<PreferencesService>()),
  );
  sl.registerLazySingleton<PaymentRepository>(
    () => PaymentRepository(sl<ShopService>(), sl<RazorpayCheckout>()),
  );
  sl.registerLazySingleton<MarketRepository>(
    () => MarketRepository(
      sl<MarketService>(),
      sl<PreferencesService>(),
      sl<DeviceLocationService>(),
    ),
  );
  sl.registerLazySingleton<CatalogRepository>(
    () => CatalogRepository(sl<CatalogService>()),
  );
  sl.registerLazySingleton<RepairRepository>(
    () => RepairRepository(sl<RepairService>(), sl<CatalogService>()),
  );
  sl.registerLazySingleton<SellRepository>(
    () => SellRepository(sl<SellService>(), sl<CatalogService>()),
  );
  sl.registerLazySingleton<StaffRepository>(
    () => StaffRepository(sl<StaffService>(), sl<ApiService>()),
  );

  // ── Shared App States ──────────────────────────────────────────────────────
  sl.registerFactory<AuthState>(() => AuthState(sl<AuthRepository>()));
  sl.registerFactory<CartState>(() => CartState());
  sl.registerFactory<MarketState>(() => MarketState(sl<MarketRepository>()));
  // One per app, not per screen: the Store sets it and search and the product
  // listings read it, and they are never on screen at the same time.
  sl.registerLazySingleton<StoreConditionScope>(() => StoreConditionScope());
  // The same: the Store sets it, and the bar over Marketplace and Repair wears
  // it.
  sl.registerLazySingleton<StoreHeader>(
    () => StoreHeader()..restore(sl<ShopRepository>()),
  );
  // The colours the whole app is drawn in, when the shop has chosen some.
  sl.registerLazySingleton<StoreTheme>(() => StoreTheme(sl<ShopRepository>()));
}

/// Ensures dependencies are registered before resolving [T].
T resolve<T extends Object>() {
  setupDependencies();
  return sl<T>();
}
