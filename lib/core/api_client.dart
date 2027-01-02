import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  static const String baseUrl = "https://b2ktour.top/Api/User_S2k";
  static const String apiKey = "S2K_USER_SECURE_2026_P4R7Q9";
  static int? userId;
  static String? username;
  static String? s2kId;
  static String? token;

  // গ্লোবাল navigatorKey — 401 হলে লগইন পেজে পাঠানোর জন্য
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    userId = prefs.getInt('user_id');
    username = prefs.getString('username');
    s2kId = prefs.getString('s2k_id');
    token = prefs.getString('auth_token');
  }

  static Future<void> saveUser(int id, String name, String s2kid, {String? authToken}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('user_id', id);
    await prefs.setString('username', name);
    await prefs.setString('s2k_id', s2kid);
    if (authToken != null) {
      await prefs.setString('auth_token', authToken);
      token = authToken;
    }
    userId = id;
    username = name;
    s2kId = s2kid;
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
    await prefs.remove('username');
    await prefs.remove('s2k_id');
    await prefs.remove('auth_token');
    userId = null;
    username = null;
    s2kId = null;
    token = null;
  }

  static Map<String, String> get _headers => {
        "X-API-KEY": apiKey,
        "Content-Type": "application/json",
        if (token != null && token!.isNotEmpty) "Authorization": "Bearer $token",
      };

  // 401 হ্যান্ডলিং — টোকেন অকার্যকর হলে লগইন পেজে পাঠায়
  static Future<void> _handleUnauthorized() async {
    await logout();
    final ctx = navigatorKey.currentContext;
    if (ctx != null) {
      ScaffoldMessenger.of(ctx).showSnackBar(
        const SnackBar(
          content: Text("Session expired. Please login again."),
          backgroundColor: Color(0xFF3D1414),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    navigatorKey.currentState?.pushNamedAndRemoveUntil('/login', (route) => false);
  }

  static Future<Map<String, dynamic>> get(String path) async {
    final res = await http.get(
      Uri.parse("$baseUrl/$path"),
      headers: _headers,
    );
    if (res.statusCode == 401) {
      await _handleUnauthorized();
      return {"status": "error", "message": "Session expired"};
    }
    if (res.statusCode >= 400) {
      try {
        final err = jsonDecode(res.body);
        return {"status": "error", "message": err['message'] ?? "HTTP ${res.statusCode}"};
      } catch (_) {
        return {"status": "error", "message": "HTTP ${res.statusCode}"};
      }
    }
    return jsonDecode(res.body);
  }

  static Future<Map<String, dynamic>> post(
      String path, Map<String, dynamic> body) async {
    final res = await http.post(
      Uri.parse("$baseUrl/$path"),
      headers: _headers,
      body: jsonEncode(body),
    );
    if (res.statusCode == 401) {
      await _handleUnauthorized();
      return {"status": "error", "message": "Session expired"};
    }
    if (res.statusCode >= 400) {
      try {
        final err = jsonDecode(res.body);
        return {"status": "error", "message": err['message'] ?? "HTTP ${res.statusCode}"};
      } catch (_) {
        return {"status": "error", "message": "HTTP ${res.statusCode}"};
      }
    }
    return jsonDecode(res.body);
  }

  static Future<Map<String, dynamic>> uploadImage(
      String path, File file, Map<String, String> fields) async {
    final uri = Uri.parse("$baseUrl/$path");
    final request = http.MultipartRequest('POST', uri);
    request.headers["X-API-KEY"] = apiKey;
    if (token != null && token!.isNotEmpty) {
      request.headers["Authorization"] = "Bearer $token";
    }

    fields.forEach((k, v) => request.fields[k] = v);
    request.files.add(await http.MultipartFile.fromPath('image', file.path));

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);

    if (res.statusCode == 401) {
      await _handleUnauthorized();
      return {"status": "error", "message": "Session expired"};
    }
    if (res.statusCode >= 400) {
      try {
        final err = jsonDecode(res.body);
        return {"status": "error", "message": err['message'] ?? "HTTP ${res.statusCode}"};
      } catch (_) {
        return {"status": "error", "message": "HTTP ${res.statusCode}"};
      }
    }
    return jsonDecode(res.body);
  }

  // Preload splash data: auth check + home essentials
  static Future<void> preloadSplashData() async {
    try {
      await Future.wait([
        get("settings.php"),
        get("info.php"),
        get("home_data.php"),
      ]);
    } catch (_) {}
  }

  // Preload home data: all other pages in background
  static Future<void> preloadHomeData() async {
    if (userId == null) return;
    try {
      await Future.wait([
        get("profile_info.php"),
        get("wallet_info.php"),
        get("withdraw_info.php"),
        get("deposit_info.php"),
        get("dev_info.php"),
        get("promo_info.php"),
        get("notifications.php"),
        get("transactions.php?tab=deposit"),
      ]);
    } catch (_) {}
  }
}
