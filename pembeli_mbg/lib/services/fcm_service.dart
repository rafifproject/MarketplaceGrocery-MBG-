import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'api_service.dart';

class FcmService {
  static bool _initialized = false;

  /// Inisialisasi Firebase & kirim FCM token ke Laravel (khusus Android/iOS).
  static Future<void> initAndSyncToken() async {
    if (kIsWeb) return;
    try {
      if (!_initialized) {
        await Firebase.initializeApp();
        await FirebaseMessaging.instance.requestPermission();
        _initialized = true;

        FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
          ApiService.updateFcmToken(newToken).catchError((_) {});
        });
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
