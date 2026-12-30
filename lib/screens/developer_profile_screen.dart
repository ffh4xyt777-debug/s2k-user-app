import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../core/api_client.dart';
import '../core/user_message.dart';

class DeveloperProfileScreen extends StatefulWidget {
  const DeveloperProfileScreen({super.key});

  @override
  State<DeveloperProfileScreen> createState() => _DeveloperProfileScreenState();
}

class _DeveloperProfileScreenState extends State<DeveloperProfileScreen>
    with TickerProviderStateMixin {
  String devName = "R ! Y 4 Z";
  String devRole = "Full Stack DevOps Developer";
  String devBio1 = "";
  String devBio2 = "";
  String devContact = "";
  String devWebsite = "";
  String devAvatar = "";

  bool loading = true;

  late AnimationController _ringController;
  late AnimationController _verifyController;

  @override
  void initState() {
    super.initState();

    // rotating gold ring
    _ringController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    // animated verified badge
    _verifyController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _restoreDevCache();
    _loadDevInfo();
  }

  @override
  void dispose() {
    _ringController.dispose();
    _verifyController.dispose();
    super.dispose();
  }

  Future<void> _restoreDevCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString('cache_dev_info');
      if (jsonStr != null) {
        final d = jsonDecode(jsonStr);
        if (mounted) setState(() {
          devName = (d['dev_name'] ?? devName).toString();
          devRole = (d['dev_role'] ?? devRole).toString();
          devBio1 = (d['dev_bio1'] ?? '').toString();
          devBio2 = (d['dev_bio2'] ?? '').toString();
          devContact = (d['dev_contact_text'] ?? '').toString();
          devWebsite = (d['dev_website'] ?? '').toString();
          devAvatar = (d['dev_avatar'] ?? '').toString();
          loading = false;
        });
      }
    } catch (_) {}
  }

  Future<void> _saveDevCache(Map<String, dynamic> res) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cache_dev_info', jsonEncode(res));
    } catch (_) {}
  }

  Future<void> _loadDevInfo() async {
    try {
      final res = await ApiClient.get("dev_info.php");
      if (res['status'] == 'success') {
        _saveDevCache(res);
        setState(() {
          devName = (res['dev_name'] ?? devName).toString();
          devRole = (res['dev_role'] ?? devRole).toString();
          devBio1 = (res['dev_bio1'] ?? '').toString();
          devBio2 = (res['dev_bio2'] ?? '').toString();
          devContact = (res['dev_contact_text'] ?? '').toString();
          devWebsite = (res['dev_website'] ?? '').toString();
          devAvatar = (res['dev_avatar'] ?? '').toString();
        });
      }
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  Future<void> _openWebsite() async {
    final url = devWebsite.trim();
    if (url.isEmpty) {
      UserMessage.show(context, "Website link not set", type: 'error');
      return;
    }
    String finalUrl = url;
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      finalUrl = 'https://$url';
    }
    final uri = Uri.tryParse(finalUrl);
    if (uri != null) {
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        UserMessage.show(context, "Cannot open website", type: 'error');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF05070F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF05070F),
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          "Developer Profile",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                // Avatar with rotating gold ring
                Center(
                  child: SizedBox(
                    width: 170,
                    height: 170,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // glowing background
                        Container(
                          width: 150,
                          height: 150,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFFD700).withOpacity(0.35),
                                blurRadius: 40,
                                spreadRadius: 8,
                              ),
                            ],
                          ),
                        ),
                        // rotating gold dashed ring
                        AnimatedBuilder(
                          animation: _ringController,
                          builder: (_, child) {
                            return Transform.rotate(
                              angle: _ringController.value * 2 * math.pi,
                              child: child,
                            );
                          },
                          child: CustomPaint(
                            size: const Size(165, 165),
                            painter: _GoldRingPainter(),
                          ),
                        ),
                        // avatar image
                        Container(
                          width: 136,
                          height: 136,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFFFD700), width: 2.5),
                          ),
                          child: ClipOval(
                            child: devAvatar.isNotEmpty
                                ? Image.network(
                                    devAvatar,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => _fallbackAvatar(),
                                  )
                                : _fallbackAvatar(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Name with animated verified tick
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      devName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // animated verified badge
                    AnimatedBuilder(
                      animation: _verifyController,
                      builder: (_, __) {
                        final scale = 1.0 + (_verifyController.value * 0.15);
                        final rotate = (_verifyController.value - 0.5) * 0.15;
                        return Transform.rotate(
                          angle: rotate,
                          child: Transform.scale(
                            scale: scale,
                            child: const Icon(
                              Icons.verified,
                              color: Color(0xFF2563EB),
                              size: 28,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Role pill
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0B1225),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF1E3A8A)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.circle, color: Color(0xFF2563EB), size: 10),
                        const SizedBox(width: 8),
                        Text(
                          devRole,
                          style: const TextStyle(
                            color: Color(0xFF60A5FA),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // Bio 1
                if (devBio1.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D1117),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 4,
                          height: 90,
                          decoration: BoxDecoration(
                            color: const Color(0xFF2563EB),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            devBio1,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              height: 1.7,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),

                // Bio 2
                if (devBio2.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D1117),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 4,
                          height: 90,
                          decoration: BoxDecoration(
                            color: const Color(0xFF2563EB),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            devBio2,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              height: 1.7,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),

                // Contact box
                if (devContact.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A0F1F),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF1E3A8A)),
                    ),
                    child: Row(
                      children: [
                        const Text("👉", style: TextStyle(fontSize: 20)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            devContact,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 40),

                // Website button
                SizedBox(
                  height: 56,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1D4ED8),
                      foregroundColor: Colors.white,
                      elevation: 6,
                      shadowColor: const Color(0xFF1D4ED8).withOpacity(0.6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: _openWebsite,
                    icon: const Icon(Icons.language),
                    label: const Text(
                      "Website",
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 0.5),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
    );
  }

  Widget _fallbackAvatar() {
    return Container(
      color: const Color(0xFF111726),
      child: Image.asset(
        AppTheme.logoAsset,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.person, color: Colors.white54, size: 60),
      ),
    );
  }
}

class _GoldRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    final paint = Paint()
      ..shader = const SweepGradient(
        colors: [
          Color(0xFFFFD700),
          Color(0xFFFFF8B0),
          Color(0xFFFFD700),
          Color(0xFFB8860B),
          Color(0xFFFFD700),
        ],
        stops: [0.0, 0.3, 0.55, 0.8, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    const dashCount = 22;
    const gapAngle = 0.10;
    final dashAngle = (2 * math.pi / dashCount) - gapAngle;

    for (int i = 0; i < dashCount; i++) {
      final startAngle = i * (2 * math.pi / dashCount);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        dashAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GoldRingPainter oldDelegate) => false;
}
