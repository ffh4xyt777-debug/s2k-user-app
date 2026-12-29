import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../core/theme.dart';
import '../core/api_client.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? user;
  int totalMatches = 0;
  double totalWon = 0;
  bool loading = true;
  File? _localImage;
  bool uploading = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final res =
          await ApiClient.get("profile_info.php?user_id=${ApiClient.userId}");
      if (res['status'] == 'success') {
        user = res['user'];
        totalMatches = res['total_matches'] ?? 0;
        totalWon = double.tryParse("${res['total_won'] ?? 0}") ?? 0;
      }
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  // মাসে একবারের লিমিট চেক — false হলে remainingDays রিটার্ন করে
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

      // ইউজার ক্যান্সেল করলে বা গ্যালারি খালি থাকলে এরর নয়—নীরবে ফিরে যাবে
      if (picked == null) return;

      final file = File(picked.path);
      final sizeKB = (await file.length()) / 1024;
      if (sizeKB > 2048) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Image must be 2MB or less")),
        );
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
          _loadProfile();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Profile image updated")),
          );
        }
      } else {
        if (mounted) {
          setState(() => _localImage = null);
          // সার্ভার থেকে লিমিট শেষের মেসেজ এলে সুন্দর পপআপ
          final msg = (res['message'] ?? "").toString();
          if (msg.toLowerCase().contains("30 days") ||
              msg.toLowerCase().contains("limit")) {
            final left = _daysLeftForAvatar();
            _showLimitMessage(left > 0 ? left : 1);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(msg.isNotEmpty ? msg : "Upload failed")),
            );
          }
        }
      }
    } catch (_) {
      // কোনো এরর (gallery unavailable/ permission) হলেও ক্র্যাশ নয়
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
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("S2K TOUR ID copied"), duration: Duration(seconds: 1)),
    );
  }

  Future<void> _logout() async {
    await ApiClient.logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        backgroundColor: AppTheme.bg,
        body: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      );
    }

    final username = user?['username'] ?? ApiClient.username ?? 'Player';
    final s2kId = user?['s2k_id'] ?? ApiClient.s2kId ?? '#0';
    final balance = user?['balance'] ?? '0';
    final avatarUrl = user?['avatar_url'] ?? '';

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Stack(
                children: [
                  const Icon(Icons.notifications, color: Colors.white70, size: 28),
                  Positioned(
                    right: 0, top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                      child: const Text("50", style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            Center(
              child: Stack(
                children: [
                  Container(
                    width: 150, height: 150,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.primary, width: 3),
                      boxShadow: [
                        BoxShadow(color: AppTheme.primary.withOpacity(0.5), blurRadius: 30, spreadRadius: 4),
                      ],
                    ),
                    child: ClipOval(child: _buildAvatar(avatarUrl)),
                  ),
                  Positioned(
                    bottom: 0, right: 0,
                    child: GestureDetector(
                      onTap: uploading ? null : _pickImage,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.bg, width: 2),
                        ),
                        child: uploading
                            ? const SizedBox(
                                width: 20, height: 20,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Icon(Icons.add, color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.card,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: AppTheme.primary.withOpacity(0.5)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit, color: Colors.white, size: 16),
                    SizedBox(width: 6),
                    Text("Edit Profile", style: TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            Center(
              child: Text(username,
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)),
            ),
            const SizedBox(height: 6),

            Center(
              child: GestureDetector(
                onTap: () => _copyId("S2K TOUR ID: $s2kId"),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text("S2K TOUR ID $s2kId", style: const TextStyle(fontSize: 14, color: Colors.white70)),
                    const SizedBox(width: 6),
                    Icon(Icons.copy, size: 16, color: AppTheme.primary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Center(child: Container(width: 60, height: 3, color: AppTheme.primary)),
            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(child: _statBox("$totalMatches", "TOTAL MATCHES")),
                const SizedBox(width: 10),
                Expanded(child: _statBox("$balance", "BDT\nBALANCE", highlight: true)),
                const SizedBox(width: 10),
                Expanded(child: _statBox("${totalWon.toStringAsFixed(0)}", "TOTAL WON")),
              ],
            ),
            const SizedBox(height: 24),

            _menuTile(Icons.wallet, "Wallet", () {}),
            _menuTile(Icons.menu_book, "All Rules", () {}),
            _menuTile(Icons.casino, "Daily Spin", () {}),
            _menuTile(Icons.bar_chart, "Leaderboard", () {}),
            _menuTile(Icons.code, "Developer Profile", () {}),

            const SizedBox(height: 24),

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
            const SizedBox(height: 20),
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
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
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
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: highlight ? AppTheme.primary : Colors.white)),
          const SizedBox(height: 4),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10, color: Colors.white54, letterSpacing: 0.6)),
        ],
      ),
    );
  }

  Widget _menuTile(IconData icon, String title, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.primary.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppTheme.primary),
        ),
        title: Text(title,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15)),
        trailing: const Icon(Icons.chevron_right, color: Colors.white54),
        onTap: onTap,
      ),
    );
  }
}
