import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'api_client.dart';

class PushService {
  // রিটার্ন: true = পারমিশন দেওয়া হয়েছে, false = দেওয়া হয়নি
  static Future<bool> init({bool askPermission = true}) async {
    try {
      await Firebase.initializeApp();
      final messaging = FirebaseMessaging.instance;

      NotificationSettings settings = await messaging.getNotificationSettings();

      // যদি এখনো permission না দেওয়া থাকে এবং askPermission true হয়, তবে চাইব
      if (askPermission &&
          settings.authorizationStatus != AuthorizationStatus.authorized &&
          settings.authorizationStatus != AuthorizationStatus.provisional) {
        settings = await messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
      }

      final granted = settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;

      if (granted) {
        final token = await messaging.getToken();
        if (token != null && ApiClient.userId != null) {
          await _sendToken(token);
        }

        messaging.onTokenRefresh.listen((newToken) async {
          if (ApiClient.userId != null) {
            await _sendToken(newToken);
          }
        });

        FirebaseMessaging.onMessage.listen((RemoteMessage message) {});
      }

      return granted;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _sendToken(String token) async {
    try {
      await ApiClient.post("save_fcm_token.php", {
        "user_id": ApiClient.userId,
        "fcm_token": token,
      });
    } catch (_) {}
  }
}
