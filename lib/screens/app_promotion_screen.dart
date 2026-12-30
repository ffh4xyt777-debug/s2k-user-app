import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../core/api_client.dart';
import '../core/user_message.dart';

class AppPromotionScreen extends StatefulWidget {
  const AppPromotionScreen({super.key});

  @override
  State<AppPromotionScreen> createState() => _AppPromotionScreenState();
}

class _AppPromotionScreenState extends State<AppPromotionScreen> {
  String promoTitle = "App Promotion";
  String promoText = "";
  String promoLink = "";

  @override
  void initState() {
    super.initState();
    _restorePromoCache();
    _loadPromoInfo();
  }

  Future<void> _restorePromoCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString('cache_promo_info');
      if (jsonStr != null) {
        final d = jsonDecode(jsonStr);
        if (mounted) setState(() {
          promoTitle = (d['promo_title'] ?? promoTitle).toString();
          promoText = (d['promo_text'] ?? '').toString();
          promoLink = (d['promo_link'] ?? '').toString();
        });
      }
    } catch (_) {}
  }

  Future<void> _savePromoCache(Map<String, dynamic> res) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cache_promo_info', jsonEncode(res));
    } catch (_) {}
  }

  Future<void> _loadPromoInfo() async {
    try {
      final res = await ApiClient.get("promo_info.php");
      if (res['status'] == 'success') {
        _savePromoCache(res);
        setState(() {
          promoTitle = (res['promo_title'] ?? promoTitle).toString();
          promoText = (res['promo_text'] ?? '').toString();
          promoLink = (res['promo_link'] ?? '').toString();
        });
      }
    } catch (_) {}
  }

  void _copyLink() {
    if (promoLink.isEmpty) return;
    Clipboard.setData(ClipboardData(text: promoLink));
    UserMessage.show(context, "Link copied", type: 'success');
  }

  Future<void> _shareLink() async {
    if (promoLink.isEmpty) {
      UserMessage.show(context, "Link not set", type: 'error');
      return;
    }
    final uri = Uri.tryParse(promoLink);
    if (uri != null) {
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        UserMessage.show(context, "Cannot open link", type: 'error');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          "App Promotion",
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primary.withOpacity(0.25),
                  const Color(0xFF0B1024),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.primary.withOpacity(0.6), width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withOpacity(0.2),
                  blurRadius: 18,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.campaign, color: AppTheme.primary, size: 40),
                const SizedBox(height: 14),
                Text(
                  promoTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  promoText.isNotEmpty
                      ? promoText
                      : "Share this app with your friends and grow the S2K TOUR community.",
                  style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.6),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          if (promoLink.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0B0F1C),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.primary.withOpacity(0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Promotion Link",
                      style: TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 8),
                  Text(
                    promoLink,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _shareLink,
                            icon: const Icon(Icons.open_in_new),
                            label: const Text("Open Link",
                                style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 46,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.primary,
                            side: BorderSide(color: AppTheme.primary.withOpacity(0.6)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _copyLink,
                          icon: const Icon(Icons.copy),
                          label: const Text("Copy"),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
