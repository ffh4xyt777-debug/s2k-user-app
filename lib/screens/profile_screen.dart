import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../core/api_client.dart';
import '../core/user_message.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic>? user;
  int totalMatches = 0;
  double totalWon = 0;
  bool loading = true;
  File? _localImage;
  bool uploading = false;
  late AnimationController _rotationController;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _loadProfileFast();
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  Future<void> _loadProfileFast() async {
    try {
      final res =
          await ApiClient.get("profile_info.php?user_id=${ApiClient.userId}");
      if (res['status'] == 'success') {
        setState(() {
          user = res['user'];
          totalMatches = res['total_matches'] ?? 0;
          totalWon = double.tryParse("${res['total_won'] ?? 0}") ?? 0;
        });
      }
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  int _daysLeftForAvatar() {
    final last = user?['last_avatar_change'];
    if (last == null || last.toString().isEmpty) return 0;
    try {
      final lastDate = DateTime.parse(last.toString());
      final passed = DateTime.now().difference(lastDate).inDays;
      return passed >= 30 ? 0 : (30 - passed);
    } catch (_) {
      return 0;
    }
  }

  void _showLimitMessage(int daysLeft) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: AppTheme.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppTheme.primary.withOpacity(0.5)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.lock_clock, color: AppTheme.primary, size: 40),
              ),
              const SizedBox(height: 16),
              const Text(
                "Limit Reached",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Your profile image change limit for this month is over.\nPlease wait $daysLeft more day${daysLeft > 1 ? 's' : ''} to update again.",
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Got it", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    final daysLeft = _daysLeftForAvatar();
    if (daysLeft > 0) {
      _showLimitMessage(daysLeft);
      return;
    }

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
        maxWidth: 800,
      );

      if (picked == null) return;

      final file = File(picked.path);
      final sizeKB = (await file.length()) / 1024;
      if (sizeKB > 2048) {
        UserMessage.show(context, "Image must be 2MB or less", type: 'error');
        return;
      }

      setState(() {
        _localImage = file;
        uploading = true;
      });

      final res = await ApiClient.uploadImage(
        "upload_avatar.php",
        file,
        {"user_id": "${ApiClient.userId}"},
      );

      if (res['status'] == 'success') {
        if (mounted) {
          setState(() => _localImage = null);
          _loadProfileFast();
          UserMessage.show(context, "Profile image updated", type: 'success');
        }
      } else {
        if (mounted) {
          setState(() => _localImage = null);
          final msg = (res['message'] ?? "").toString();
          if (msg.toLowerCase().contains("30 days") ||
              msg.toLowerCase().contains("limit")) {
            final left = _daysLeftForAvatar();
            _showLimitMessage(left > 0 ? left : 1);
          } else {
            UserMessage.show(context, msg.isNotEmpty ? msg : "Upload failed", type: 'error');
          }
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _localImage = null;
          uploading = false;
        });
      }
    }

    if (mounted) setState(() => uploading = false);
  }

  void _copyId(String id) {
    Clipboard.setData(ClipboardData(text: id));
    UserMessage.show(context, "S2K TOUR ID copied", type: 'success');
  }

  Future<void> _logout() async {
    await ApiClient.logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  Future<void> _openSupport() async {
    final url = AppTheme.supportLink.trim();
    if (url.isEmpty) {
      UserMessage.show(context, "Support link not set", type: 'error');
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri != null) {
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        UserMessage.show(context, "Cannot open support", type: 'error');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final username = user?['username'] ?? ApiClient.username ?? 'Player';
    final s2kId = user?['s2k_id'] ?? ApiClient.s2kId ?? '#0';
    final balance = user?['balance'] ?? '0';
    final avatarUrl = user?['avatar_url'] ?? '';

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              children: [
                const SizedBox(height: 10),

                // প্রোফাইল লোগো (ছোট) + ঘূর্ণায়মান গোল রিং
                Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 130,
                        height: 130,
                        child: RotationTransition(
                          turns: _rotationController,
                          child: CustomPaint(
                            painter: _DashedCirclePainter(color: AppTheme.primary),
                          ),
                        ),
                      ),
                      Container(
                        width: 110, height: 110,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                                color: AppTheme.primary.withOpacity(0.5),
                                blurRadius: 25,
                                spreadRadius: 3),
                          ],
                        ),
                        child: ClipOval(child: _buildAvatar(avatarUrl)),
                      ),
                      Positioned(
                        bottom: 0, right: 0,
                        child: GestureDetector(
                          onTap: uploading ? null : _pickImage,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppTheme.primary,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppTheme.bg, width: 2),
                            ),
                            child: uploading
                                ? const SizedBox(
                                    width: 18, height: 18,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                  )
                                : const Icon(Icons.add, color: Colors.white, size: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Edit Profile বাটন
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.card,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: AppTheme.primary.withOpacity(0.5)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.edit, color: Colors.white, size: 15),
                        SizedBox(width: 6),
                        Text("Edit Profile", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Username
                Center(
                  child: Text(username,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
                const SizedBox(height: 4),

                // S2K TOUR ID + কপি
                Center(
                  child: GestureDetector(
                    onTap: () => _copyId("S2K TOUR ID: $s2kId"),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text("S2K TOUR ID $s2kId", style: const TextStyle(fontSize: 13, color: Colors.white70)),
                        const SizedBox(width: 6),
                        Icon(Icons.copy, size: 15, color: AppTheme.primary),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Center(child: Container(width: 60, height: 3, color: AppTheme.primary)),
                const SizedBox(height: 22),

                // ৩টি স্ট্যাট বক্স
                Row(
                  children: [
                    Expanded(child: _statBox("$totalMatches", "TOTAL MATCHES")),
                    const SizedBox(width: 10),
                    Expanded(child: _statBox("$balance", "BDT\nBALANCE", highlight: true)),
                    const SizedBox(width: 10),
                    Expanded(child: _statBox("${totalWon.toStringAsFixed(0)}", "TOTAL WON")),
                  ],
                ),
                const SizedBox(height: 22),

                // মেনু টাইল
                _menuTile(Icons.wallet, "Wallet", () {}),
                _menuTile(Icons.menu_book, "All Rules", () {}),
                _menuTile(Icons.casino, "Daily Spin", () {}),
                _menuTile(Icons.bar_chart, "Leaderboard", () {}),
                _menuTile(Icons.code, "Developer Profile", () {}),

                const SizedBox(height: 22),

                // Logout
                SizedBox(
                  height: 54,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _logout,
                    icon: const Icon(Icons.logout),
                    label: const Text("Logout", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 80), // সাপোর্ট বাটনের নিচে জায়গা
              ],
            ),

            // ভাসমান সাপোর্ট বাটন (নিচে ডানদিকে)
            Positioned(
              right: 16,
              bottom: 16,
              child: GestureDetector(
                onTap: _openSupport,
                child: Container(
                  width: 56, height: 56,
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withOpacity(0.5),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.chat_bubble, color: Colors.white, size: 26),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(String avatarUrl) {
    if (_localImage != null) {
      return Image.file(_localImage!, fit: BoxFit.cover);
    }
    if (avatarUrl.isNotEmpty) {
      return Image.network(avatarUrl, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Image.asset(AppTheme.logoAsset, fit: BoxFit.cover));
    }
    return Image.asset(AppTheme.logoAsset, fit: BoxFit.cover);
  }

  Widget _statBox(String value, String label, {bool highlight = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: highlight ? AppTheme.primary : Colors.white12,
            width: highlight ? 1.5 : 1),
      ),
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: highlight ? AppTheme.primary : Colors.white)),
          const SizedBox(height: 4),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 9.5, color: Colors.white54, letterSpacing: 0.5)),
        ],
      ),
    );
  }

  Widget _menuTile(IconData icon, String title, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.primary.withOpacity(0.35)),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.primary.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.primary.withOpacity(0.4)),
          ),
          child: Icon(icon, color: AppTheme.primary, size: 20),
        ),
        title: Text(title,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
        trailing: const Icon(Icons.chevron_right, color: Colors.white54),
        onTap: onTap,
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  final Color color;
  _DashedCirclePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    const dashCount = 18;
    const gapAngle = 0.14;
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
  bool shouldRepaint(covariant _DashedCirclePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
