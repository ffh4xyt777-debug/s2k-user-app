import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  static const String baseUrl = "https://b2ktour.top/Api/User_S2k";
  static int? userId;
  static String? username;
  static String? s2kId;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    userId = prefs.getInt('user_id');
    username = prefs.getString('username');
    s2kId = prefs.getString('s2k_id');
  }

  static Future<void> saveUser(int id, String name, String s2kid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('user_id', id);
    await prefs.setString('username', name);
    await prefs.setString('s2k_id', s2kid);
    userId = id;
    username = name;
    s2kId = s2kid;
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
    await prefs.remove('username');
    await prefs.remove('s2k_id');
    userId = null;
    username = null;
    s2kId = null;
  }

  static Future<Map<String, dynamic>> get(String path) async {
    final res = await http.get(Uri.parse("$baseUrl/$path"));
    return jsonDecode(res.body);
  }

  static Future<Map<String, dynamic>> post(
      String path, Map<String, dynamic> body) async {
    final res = await http.post(
      Uri.parse("$baseUrl/$path"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(body),
    );
    return jsonDecode(res.body);
  }

  // মাল্টিপার্ট ফাইল আপলোড (প্রোফাইল ছবি)
  static Future<Map<String, dynamic>> uploadImage(
      String path, File file, Map<String, String> fields) async {
    final uri = Uri.parse("$baseUrl/$path");
    final request = http.MultipartRequest('POST', uri);

    fields.forEach((k, v) => request.fields[k] = v);
    request.files.add(await http.MultipartFile.fromPath('image', file.path));

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    return jsonDecode(res.body);
  }
}
