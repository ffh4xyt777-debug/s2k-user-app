import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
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
  List<dynamic> sliders = [];
  Map<String, dynamic> categories = {'BR': [], 'SQUAD': []};
  int unread = 0;
  bool noticeShown = false;
  int _navIndex = 2;
  int _currentSlide = 0;
  final PageController _pageCtrl = PageController();

  @override
  void initState() {
    super.initState();
    _checkBanAndLoad();
  }

  Future<void> _checkBanAndLoad() async {
    // ১. ব্যান চেক
    try {
      final banRes = await ApiClient.get("check_ban.php?user_id=${ApiClient.userId}");
      if (banRes['status'] == 'success' && banRes['is_banned'] == 1) {
        _showBanDialog(banRes['ban_until'], banRes['ban_reason'] ?? '');
        return; // ব্যান হলে হোম লোড হবে না
      }
    } catch (_) {}

    // ২. ডাটা লোড
    _refreshInBackground();
  }

  Future<void> _refreshInBackground() async {
    try {
      final results = await Future.wait([
        ApiClient.get("info.php?user_id=${ApiClient.userId}"),
        ApiClient.get("home_data.php"),
      ]);

      final infoRes = results[0];
      final homeRes = results[1];

      if (infoRes['status'] == 'success' || infoRes['success'] == true) {
        user = infoRes['user'] ?? infoRes['data'];
        unread = infoRes['unread_notifications'] ?? 0;
        if (infoRes['welcome_notice'] != null) {
          AppTheme.applyWelcome(infoRes['welcome_notice']);
        }
      }

      if (homeRes['status'] == 'success') {
        sliders = homeRes['sliders'] ?? [];
        categories = homeRes['categories'] ?? {'BR': [], 'SQUAD': []};
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {});

    if (!noticeShown) {
      noticeShown = true;
      Future.delayed(const Duration(milliseconds: 150), () {
        if (mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => WelcomeNotice(onContinue: () {}),
          );
        }
      });
    }
  }

  void _showBanDialog(dynamic banUntil, String reason) {
    final isTemp = banUntil != null && banUntil.toString().isNotEmpty;
    DateTime? untilDate;
    if (isTemp) {
      try {
        untilDate = DateTime.parse(banUntil.toString());
      } catch (_) {}
    }

    Timer? timer;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setLocal) {
          String remaining = "";
          if (isTemp && untilDate != null) {
            final diff = untilDate.difference(DateTime.now());
            if (diff.isNegative) {
              remaining = "00:00:00";
              if (timer != null) timer!.cancel();
            } else {
              final h = diff.inHours.toString().padLeft(2, '0');
              final m = (diff.inMinutes % 60).toString().padLeft(2, '0');
              final s = (diff.inSeconds % 60).toString().padLeft(2, '0');
              remaining = "$h:$m:$s";
            }
          }

          if (timer == null && isTemp) {
            timer = Timer.periodic(const Duration(seconds: 1), (_) {
              if (mounted) setLocal(() {});
            });
          }

          return Dialog(
            backgroundColor: AppTheme.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: Colors.redAccent, width: 1.5),
            ),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.block, color: Colors.redAccent, size: 42),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    "Account Banned",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 12),
                  if (reason.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        children: [
                          const Text("Reason:", style: TextStyle(color: Colors.white54, fontSize: 11)),
                          const SizedBox(height: 4),
                          Text(reason,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white, fontSize: 14)),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  if (isTemp)
                    Text(
                      "Temporary Ban — Unban in:\n$remaining",
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.amber, fontSize: 16, fontWeight: FontWeight.bold),
                    )
                  else
                    const Text(
                      "Permanent Ban — Contact support for more info",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.redAccent, fontSize: 13),
                    ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () {
                        if (timer != null) timer!.cancel();
                        SystemNavigator.pop(); // অ্যাপ থেকে বের
                      },
                      child: const Text("Exit App", style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _copyId(String id) {
    Clipboard.setData(ClipboardData(text: id));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("S2K TOUR ID copied"), duration: Duration(seconds: 1)),
    );
  }

  Future<void> _openMedia(String url) async {
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s2kId = user?['s2k_id'] ?? ApiClient.s2kId ?? '#0';
    final username = user?['username'] ?? ApiClient.username ?? 'Player';
    final balance = user?['balance'] ?? '0';

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.primary, width: 2),
                  ),
                  child: ClipOval(child: Image.asset(AppTheme.logoAsset, fit: BoxFit.cover)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("WELCOME BACK,",
                          style: TextStyle(fontSize: 10, color: Colors.white54, letterSpacing: 1)),
                      Text(username,
                          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Colors.white)),
                      GestureDetector(
                        onTap: () => _copyId("S2K TOUR ID: $s2kId"),
                        child: Row(
                          children: [
                            Text("S2K TOUR ID: $s2kId",
                                style: TextStyle(fontSize: 12, color: AppTheme.primary, fontWeight: FontWeight.w600)),
                            const SizedBox(width: 4),
                            Icon(Icons.copy, size: 12, color: AppTheme.primary),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Stack(
                  children: [
                    const Icon(Icons.notifications, size: 28, color: Colors.white70),
                    if (unread > 0)
                      Positioned(
                        right: 0, top: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                          child: Text("$unread", style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 10),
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
                      Text("৳ $balance", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            if (sliders.isNotEmpty)
              SizedBox(
                height: 165,
                child: PageView.builder(
                  controller: _pageCtrl,
                  itemCount: sliders.length,
                  onPageChanged: (i) => setState(() => _currentSlide = i),
                  itemBuilder: (_, i) {
                    final s = sliders[i];
                    final isVideo = s['media_type'] == 'video';
                    return GestureDetector(
                      onTap: () {
                      final url = (s['video_url'] ?? '').toString().isNotEmpty
                          ? s['video_url']
                          : s['media_url'];
                      if (url != null && url.toString().isNotEmpty) {
                        _openMedia(url.toString());
                      }
                    },
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.primary.withOpacity(0.5)),
                          image: !isVideo
                              ? DecorationImage(image: NetworkImage(s['media_url']), fit: BoxFit.cover)
                              : null,
                          gradient: isVideo
                              ? const LinearGradient(colors: [Color(0xFF071633), Color(0xFF1C2B6E)])
                              : null,
                        ),
                        child: isVideo
                            ? const Center(child: Icon(Icons.play_circle_fill, size: 56, color: Colors.white))
                            : null,
                      ),
                    );
                  },
                ),
              )
            else
              Container(
                height: 165,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.primary.withOpacity(0.5)),
                  gradient: const LinearGradient(colors: [Color(0xFF071633), Color(0xFF1C2B6E)]),
                ),
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("HOW TO PLAY", style: TextStyle(fontSize: 13, color: Colors.white70)),
                    Text("FREE FIRE", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.primary)),
                    const Text("MATCHES?", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text("Watch complete video tutorial inside", style: TextStyle(fontSize: 11, color: Colors.white60)),
                  ],
                ),
              ),

            if (sliders.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    sliders.length,
                    (i) => Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: _currentSlide == i ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: _currentSlide == i ? AppTheme.primary : Colors.white24,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 22),

            _sectionTitle("BR MATCH"),
            const SizedBox(height: 12),
            _categoryGrid(categories['BR'] ?? []),
            const SizedBox(height: 22),

            _sectionTitle("SQUAD MATCHES"),
            const SizedBox(height: 12),
            _categoryGrid(categories['SQUAD'] ?? []),
          ],
        ),
      ),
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

  Widget _sectionTitle(String t) => Row(
        children: [
          Container(width: 4, height: 18, color: AppTheme.primary),
          const SizedBox(width: 8),
          Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
        ],
      );

  Widget _categoryGrid(List<dynamic> list) {
    if (list.isEmpty) return const SizedBox(height: 8);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.9,
      ),
      itemCount: list.length,
      itemBuilder: (_, i) => _AnimatedCategoryCard(category: list[i]),
    );
  }
}

class _AnimatedCategoryCard extends StatefulWidget {
  final Map<String, dynamic> category;
  const _AnimatedCategoryCard({required this.category});

  @override
  State<_AnimatedCategoryCard> createState() => _AnimatedCategoryCardState();
}

class _AnimatedCategoryCardState extends State<_AnimatedCategoryCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
      lowerBound: 0.94,
      upperBound: 1.0,
      value: 1.0,
    );
    _scale = _ctrl;
  }

  void _onTapDown(_) => _ctrl.reverse();
  void _onTapUp(_) => _ctrl.forward();
  void _onTapCancel() => _ctrl.forward();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.category;
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.primary.withOpacity(0.55), width: 1.3),
            boxShadow: [
              BoxShadow(color: AppTheme.primary.withOpacity(0.15), blurRadius: 14),
            ],
          ),
          child: Column(
            children: [
              Expanded(
                flex: 3,
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
                    gradient: LinearGradient(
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
                        c['title'] ?? '',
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
              ),
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(c['title'] ?? '',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.circle, color: Colors.greenAccent, size: 8),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              c['subtitle'] ?? '',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11, color: Colors.greenAccent),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
