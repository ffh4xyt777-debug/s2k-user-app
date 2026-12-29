import 'package:flutter/material.dart';

class AppTheme {
  // ===== ফিক্সড ব্র্যান্ডিং =====
  static const String appName = "S2K TOUR";
  static const String logoAsset = "assets/s2k_logo.png";
  static const String versionText = "VERSION 1.0.0";

  // ===== ডাইনামিক কালার (Admin থেকে পরিবর্তনযোগ্য) =====
  static Color primary = const Color(0xFF1A3BFF); // Blue glow (ডিফল্ট)
  static Color secondary = const Color(0xFF000000);
  static Color bg = const Color(0xFF000000);
  static Color card = const Color(0xFF1A1A1A);
  static Color splashBg = const Color(0xFF000000);
  static Color splashGlow = const Color(0xFF1A3BFF);
  static Color splashText = const Color(0xFF2B5CFF);
  static Color accentText = const Color(0xFF1A3BFF);

  static bool maintenanceMode = false;

  // ভিডিও টিউটোরিয়াল ও ওয়েলকাম নোটিশ (Admin controlled)
  static String videoUrl = "";
  static String supportLink = "https://t.me/s2ktoursupport";
  static String howAddMoneyLink = "";
  static String howJoinMatchLink = "";
  static String howWithdrawLink = "";
  static String videoTitle = "account khulte na parle ei khane click kore video dekhun";
  static String welcomeTitle = "WELCOME NOTICE";
  static String welcomeText = "";
  static String welcomeButton = "READ ALL TO CONTINUE";

  static Color parseHex(String? hex, Color fallback) {
    if (hex == null || hex.isEmpty) return fallback;
    try {
      hex = hex.replaceAll('#', '');
      if (hex.length == 6) hex = 'FF$hex';
      return Color(int.parse('0x$hex'));
    } catch (_) {
      return fallback;
    }
  }

  static void applySettings(Map<String, dynamic> s) {
    maintenanceMode = (s['maintenance_mode'] == 1 || s['maintenance_mode'] == true);
    primary = parseHex(s['primary_color'], primary);
    bg = parseHex(s['bg_color'], bg);
    card = parseHex(s['card_color'], card);
    splashBg = parseHex(s['splash_bg_color'], splashBg);
    splashGlow = parseHex(s['splash_glow_color'], primary);
    splashText = parseHex(s['splash_text_color'], primary);
    accentText = primary;
    if (s['video_url'] != null) videoUrl = s['video_url'];
    if (s['support_link'] != null && s['support_link'].toString().isNotEmpty) supportLink = s['support_link'];
    if (s['how_add_money_link'] != null) howAddMoneyLink = s['how_add_money_link'];
    if (s['how_join_match_link'] != null) howJoinMatchLink = s['how_join_match_link'];
    if (s['how_withdraw_link'] != null) howWithdrawLink = s['how_withdraw_link'];
    if (s['video_title'] != null && s['video_title'].toString().isNotEmpty) videoTitle = s['video_title'];
  }

  static void applyWelcome(Map<String, dynamic> w) {
    welcomeTitle = w['title'] ?? welcomeTitle;
    welcomeText = w['text'] ?? welcomeText;
    welcomeButton = w['button'] ?? welcomeButton;
  }

  static ThemeData build() {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      primaryColor: primary,
      cardColor: card,
      fontFamily: 'Roboto',
      colorScheme: ColorScheme.dark(
        primary: primary,
        secondary: primary,
        surface: card,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
    );
  }
}