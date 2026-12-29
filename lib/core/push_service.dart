import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'api_client.dart';

class PushService {
  static Future<void> init() async {
    try {
      await Firebase.initializeApp();
      final messaging = FirebaseMessaging.instance;

      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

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
    } catch (_) {}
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
