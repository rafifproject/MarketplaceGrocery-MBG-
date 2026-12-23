import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'api_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

class FcmService {
  static bool _initialized = false;

  static const AndroidNotificationChannel _highChannel =
      AndroidNotificationChannel(
    'mbg_high_importance_channel',
    'Notifikasi My Big Grocery',
    description: 'Notifikasi pesanan, chat, dan promo My Big Grocery.',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  /// Inisialisasi Firebase, channel notifikasi Android, & sinkronisasi FCM token ke Laravel.
  static Future<void> initAndSyncToken() async {
    if (kIsWeb) return;
    try {
      if (!_initialized) {
        await Firebase.initializeApp();
        FirebaseMessaging.onBackgroundMessage(
          firebaseMessagingBackgroundHandler,
        );

        await FirebaseMessaging.instance.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );

        const androidInit =
            AndroidInitializationSettings('@mipmap/ic_launcher');
        await _localNotifications.initialize(
          const InitializationSettings(android: androidInit),
        );

        final androidPlugin = _localNotifications
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.createNotificationChannel(_highChannel);
        await androidPlugin?.requestNotificationsPermission();

        await FirebaseMessaging.instance
            .setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );

        FirebaseMessaging.onMessage.listen((RemoteMessage message) {
          final notification = message.notification;
          if (notification == null) return;
          _localNotifications.show(
            notification.hashCode,
            notification.title ?? 'My Big Grocery Seller',
            notification.body ?? '',
            NotificationDetails(
              android: AndroidNotificationDetails(
                _highChannel.id,
                _highChannel.name,
                channelDescription: _highChannel.description,
                importance: Importance.max,
                priority: Priority.high,
                playSound: true,
                enableVibration: true,
                icon: '@mipmap/ic_launcher',
              ),
            ),
          );
        });

        FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
          ApiService.updateFcmToken(newToken).catchError((_) {});
        });

        _initialized = true;
      }

      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await ApiService.updateFcmToken(token);
      }
    } catch (_) {
      // Abaikan jika dijalankan di environment tanpa Google Play Services
    }
  }
}
