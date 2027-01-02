import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../theme/app_palette.dart';

/// Shows a message as a notification of the phone while the app is open.
///
/// Android shows a push message by itself only when the app is closed or in the
/// background. This also makes the channel both kinds use, one that slides in
/// at the top; without it Android puts them, quietly, under "Miscellaneous".
///
/// Only Android: an iPhone shows them itself, see
/// `setForegroundNotificationPresentationOptions`.
class PhoneNotifications {
  PhoneNotifications([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// The same id is in AndroidManifest.xml, for when the app is closed.
  /// Android keeps the importance a channel was made with: another importance
  /// needs another id.
  static const channel = AndroidNotificationChannel(
    'icon_updates',
    'Orders and messages',
    description: 'News about your orders, bookings, repairs and chats',
    importance: Importance.high,
  );

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// [onTap] gets the message of a notification that was tapped. The answer is
  /// the message whose notification started the app, if one did.
  Future<RemoteMessage?> initialize(
    void Function(RemoteMessage message) onTap,
  ) async {
    if (!_isAndroid) return null;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_notification'),
        ),
        onDidReceiveNotificationResponse: (response) =>
            onTap(_message(response.payload)),
      );
      await _android?.createNotificationChannel(channel);
      _ready = true;
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        return _message(launch!.notificationResponse?.payload);
      }
    } catch (e) {
      debugPrint('Phone notifications are off: $e');
    }
    return null;
  }

  /// False when the phone did not show it, such as when the customer has
  /// switched notifications off.
  Future<bool> show(RemoteMessage message) async {
    final note = message.notification;
    if (!_ready || note == null) return false;
    try {
      if (!(await _android?.areNotificationsEnabled() ?? false)) return false;
      await _plugin.show(
        id:
            (message.messageId ?? '${note.title}${note.body}').hashCode &
            0x7fffffff,
        title: note.title,
        body: note.body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            importance: Importance.high,
            priority: Priority.high,
            color: AppPalette.midnightNavyTangerineLight.actionPrimary,
            styleInformation: BigTextStyleInformation(note.body ?? ''),
          ),
        ),
        payload: jsonEncode(message.data),
      );
      return true;
    } catch (e) {
      debugPrint('Phone notification failed: $e');
      return false;
    }
  }

  static RemoteMessage _message(String? payload) => RemoteMessage(
    data: payload == null || payload.isEmpty
        ? const {}
        : Map<String, dynamic>.from(jsonDecode(payload) as Map),
  );
}
