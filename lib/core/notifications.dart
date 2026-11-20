import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Local "new Pokémon discovered" notifications. They're raised by the live
/// Firestore listener, so they work while the app is open or in the
/// background, not when it's been closed completely.
class DiscoveryNotifications {
  DiscoveryNotifications._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static var _ready = false;
  static var _nextId = 0;

  static const _channel = AndroidNotificationDetails(
    'discoveries',
    'Entdeckungen',
    channelDescription: 'Neu entdeckte Pokémon',
    importance: Importance.high,
    priority: Priority.high,
  );

  static Future<void> init() async {
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_notification'),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('Notifications unavailable: $e');
    }
  }

  /// Asks for the Android 13+ notification permission.
  static Future<void> requestPermission() async {
    if (!_ready) return;
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  static Future<void> show(String title, String body) async {
    if (!_ready) return;
    await _plugin.show(
      id: _nextId++,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(android: _channel),
    );
  }
}
