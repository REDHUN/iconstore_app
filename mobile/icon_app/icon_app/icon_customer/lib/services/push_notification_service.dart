import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';
import 'api_service.dart';
import 'auth_service.dart';
import 'phone_notifications.dart';

/// Initialise Firebase from the checked-in options rather than from the native
/// config files.
///
/// Android has `google-services.json`, so a bare `initializeApp()` finds its
/// project there. iOS has no `GoogleService-Info.plist` in this repository, so
/// the same call has nothing to read and push quietly stays off on that
/// platform. `firebase_options.dart` carries both platforms' values, including
/// the iOS bundle id, so passing them explicitly is what makes iOS work and
/// keeps the two platforms reading one source.
Future<void> ensureFirebase() async {
  if (Firebase.apps.isNotEmpty) return;
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

/// Top-level handler required by `firebase_messaging` for background/terminated
/// messages.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await ensureFirebase();
  } catch (e) {
    debugPrint('FCM background init skipped: $e');
  }
}

/// Manages Firebase Cloud Messaging initialization, permission requests,
/// device token registration with Odoo (`POST /api/v1/devices`), and message
/// streams for foreground display and tap navigation.
class PushNotificationService {
  final AuthService _auth;
  final ApiService _api;
  final PhoneNotifications _phone;

  PushNotificationService(this._auth, this._api, [PhoneNotifications? phone])
    : _phone = phone ?? PhoneNotifications();

  bool _initialized = false;
  bool _permissionRequested = false;
  String? _lastSyncedToken;
  RemoteMessage? _pendingInitialMessage;

  final StreamController<RemoteMessage> _arrivalController =
      StreamController<RemoteMessage>.broadcast();
  final StreamController<RemoteMessage> _foregroundController =
      StreamController<RemoteMessage>.broadcast();
  final StreamController<RemoteMessage> _tapController =
      StreamController<RemoteMessage>.broadcast();

  /// All messages that come while the app is open, whoever shows them.
  Stream<RemoteMessage> get onMessageArrived => _arrivalController.stream;

  /// Messages that came while the app is open and that the phone did not show.
  Stream<RemoteMessage> get onForegroundMessage => _foregroundController.stream;
  Stream<RemoteMessage> get onNotificationTap => _tapController.stream;

  /// Returns and clears any notification that launched the app from a
  /// terminated state.
  RemoteMessage? consumeInitialMessage() {
    final msg = _pendingInitialMessage;
    _pendingInitialMessage = null;
    return msg;
  }

  String get _platformName {
    if (kIsWeb) return 'web';
    return defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
  }

  /// Initializes Firebase and subscribes to FCM token and message streams.
  ///
  /// Safe to call even when `google-services.json` / `GoogleService-Info.plist`
  /// is not configured yet: initialization errors are caught and logged so the
  /// rest of the app continues to work using in-app notifications.
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await ensureFirebase();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // ignore: deprecated_member_use
      messaging.onTokenRefresh.listen((newToken) {
        _lastSyncedToken = null;
        syncToken(overrideToken: newToken);
      });

      FirebaseMessaging.onMessage.listen(showMessage);
      FirebaseMessaging.onMessageOpenedApp.listen(_tapController.add);

      final shownByApp = await _phone.initialize(_tapController.add);
      _pendingInitialMessage =
          await messaging.getInitialMessage() ?? shownByApp;

      _initialized = true;
    } catch (e) {
      debugPrint('PushNotificationService init skipped: $e');
    }
  }

  /// Shows a message that came while the app is open.
  @visibleForTesting
  Future<void> showMessage(RemoteMessage message) async {
    _arrivalController.add(message);
    if (!await _phone.show(message)) _foregroundController.add(message);
  }

  /// Requests notification permission once per session (after splash/onboarding)
  /// and syncs the FCM token if the user is already authenticated.
  Future<void> requestPermission() async {
    if (!_initialized || _permissionRequested) return;
    _permissionRequested = true;
    try {
      await FirebaseMessaging.instance.requestPermission();
      if (_api.hasToken) {
        await syncToken();
      }
    } catch (e) {
      debugPrint('Push permission request failed: $e');
    }
  }

  /// Registers the current device's FCM token with Odoo when authenticated.
  Future<void> syncToken({String? overrideToken}) async {
    if (!_initialized || !_api.hasToken) return;
    try {
      final messaging = FirebaseMessaging.instance;
      if (!_permissionRequested) {
        _permissionRequested = true;
        await messaging.requestPermission();
      }
      // ignore: deprecated_member_use
      final token = overrideToken ?? await messaging.getToken();
      if (token == null || token.isEmpty || token == _lastSyncedToken) return;
      await _auth.registerDevice(pushToken: token, platform: _platformName);
      _lastSyncedToken = token;
    } catch (e) {
      debugPrint('FCM token sync failed: $e');
    }
  }

  /// Clears the push token on the active Odoo session before logout.
  Future<void> clearToken() async {
    if (!_api.hasToken || _lastSyncedToken == null) {
      _lastSyncedToken = null;
      return;
    }
    try {
      await _auth.registerDevice(pushToken: null, platform: _platformName);
    } catch (e) {
      debugPrint('FCM token clear failed: $e');
    } finally {
      _lastSyncedToken = null;
    }
  }
}
