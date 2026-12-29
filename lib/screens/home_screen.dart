import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/api_client.dart';
import 'welcome_notice.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? user;
  Map<String, dynamic>? counts;
  String bannerUrl = "";
  int unread = 0;
  bool loading = true;
  bool noticeShown = false;
  int _navIndex = 2;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    try {
      final res = await ApiClient.get("info.php?user_id=${ApiClient.userId}");
      if (res['status'] == 'success' || res['success'] == true) {
        user = res['user'] ?? res['data'];
        counts = res['match_counts'] ?? {'SOLO': 0, 'DUO': 0, 'SQUAD': 0};
        bannerUrl = res['banner_url'] ?? '';
        unread = res['unread_notifications'] ?? 0;
        if (res['welcome_notice'] != null) {
          AppTheme.applyWelcome(res['welcome_notice']);
        }
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() => loading = false);

    // হোমে আসার সাথে সাথে Welcome Notice পপআপ দেখাবে
    if (!noticeShown) {
      noticeShown = true;
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => WelcomeNotice(
              onContinue: () {},
            ),
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Scaffold(
        backgroundColor: AppTheme.bg,
        body: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      );
    }

    final s2kId = user?['s2k_id'] ?? ApiClient.s2kId ?? '#0';
    final username = user?['username'] ?? ApiClient.username ?? 'Player';
    final balance = user?['balance'] ?? '0';

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ===== Top Header =====
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.primary, width: 2),
                  ),
                  child: ClipOval(
                    child: Image.asset(AppTheme.logoAsset, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "WELCOME BACK,",
                        style: TextStyle(fontSize: 10, color: Colors.white54, letterSpacing: 1),
                      ),
                      Text(
                        username,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            "S2K TOUR ID: $s2kId",
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.copy, size: 12, color: AppTheme.primary),
                        ],
                      ),
                    ],
                  ),
                ),
                // Notification Bell
                Stack(
                  children: [
                    const Icon(Icons.notifications, size: 28, color: Colors.white70),
                    if (unread > 0)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            "$unread",
                            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 10),
                // Balance Chip
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A1230),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppTheme.primary.withOpacity(0.6)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.account_balance_wallet, size: 15, color: AppTheme.primary),
                      const SizedBox(width: 5),
                      Text(
                        "৳ $balance",
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // ===== Banner Slider =====
            Container(
              height: 165,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.primary.withOpacity(0.5)),
                gradient: const LinearGradient(
                  colors: [Color(0xFF071633), Color(0xFF1C2B6E)],
                ),
                image: bannerUrl.isNotEmpty
                    ? DecorationImage(image: NetworkImage(bannerUrl), fit: BoxFit.cover)
                    : null,
              ),
              padding: const EdgeInsets.all(18),
              child: bannerUrl.isEmpty
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          "HOW TO PLAY",
                          style: TextStyle(fontSize: 13, color: Colors.white70),
                        ),
                        Text(
                          "FREE FIRE",
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primary,
                          ),
                        ),
                        const Text(
                          "MATCHES?",
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Watch complete video tutorial inside",
                          style: TextStyle(fontSize: 11, color: Colors.white60),
                        ),
                      ],
                    )
                  : null,
            ),
            const SizedBox(height: 22),

            // ===== BR MATCH =====
            Row(
              children: [
                Container(width: 4, height: 18, color: AppTheme.primary),
                const SizedBox(width: 8),
                const Text(
                  "BR MATCH",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _matchCategoryCard(
                    title: "BR SOLO",
                    liveText: "${counts?['SOLO'] ?? 12} Matches Live",
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _matchCategoryCard(
                    title: "BR DUO",
                    liveText: "${counts?['DUO'] ?? 15} Matches Live",
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // ===== SQUAD MATCHES =====
            Row(
              children: [
                Container(width: 4, height: 18, color: AppTheme.primary),
                const SizedBox(width: 8),
                const Text(
                  "SQUAD MATCHES",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _matchCategoryCard(
                    title: "BR E-SPORTS",
                    liveText: "Pro League",
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _matchCategoryCard(
                    title: "CS 4V4",
                    liveText: "Clash Squad",
                  ),
                ),
              ],
            ),
          ],
        ),
      ),

      // ===== Bottom Navigation =====
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navIndex,
        onTap: (i) => setState(() => _navIndex = i),
        backgroundColor: const Color(0xFF0A0A0A),
        selectedItemColor: AppTheme.primary,
        unselectedItemColor: Colors.white54,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.store), label: "Store"),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: "Results"),
          BottomNavigationBarItem(icon: Icon(Icons.sports_esports), label: "Play"),
          BottomNavigationBarItem(icon: Icon(Icons.emoji_events), label: "My Matches"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
        ],
      ),
    );
  }

  // ম্যাচ ক্যাটাগরি কার্ড (হুবহু স্ক্রিনশটের মতো হেক্সাগন ব্যাকগ্রাউন্ড স্টাইল)
  Widget _matchCategoryCard({required String title, required String liveText}) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primary.withOpacity(0.55), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withOpacity(0.15),
            blurRadius: 14,
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            height: 105,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
              gradient: const LinearGradient(
                colors: [Color(0xFF071738), Color(0xFF0F2D75)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shield, size: 38, color: AppTheme.primary),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            child: Column(
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.circle, color: Colors.greenAccent, size: 8),
                    const SizedBox(width: 5),
                    Text(
                      liveText,
                      style: const TextStyle(fontSize: 11, color: Colors.greenAccent),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}