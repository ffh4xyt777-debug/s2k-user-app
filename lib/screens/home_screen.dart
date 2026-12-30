import 'wallet_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:math' as math;
import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../core/api_client.dart';
import '../core/user_message.dart';
import 'welcome_notice.dart';
import 'profile_screen.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic>? user;
  List<dynamic> sliders = [];
  Map<String, dynamic> categories = {
    'BR': [
      {'title': 'BR SOLO', 'subtitle': 'Matches Live', 'image_url': ''},
      {'title': 'BR DUO', 'subtitle': 'Matches Live', 'image_url': ''},
    ],
    'SQUAD': [
      {'title': 'BR E-SPORTS', 'subtitle': 'Pro League', 'image_url': ''},
      {'title': 'CS 4V4', 'subtitle': 'Clash Squad', 'image_url': ''},
    ],
    'LONEWOLF': [],
    'HEADSHOT': [],
    'SURVIVE': [],
  };
  int unread = 0;
  bool noticeShown = false;
  int _navIndex = 2;
  int _currentTab = 0; // 0 = home, 1 = profile
  int _currentSlide = 0;
  final PageController _pageCtrl = PageController();
  final Map<String, ImageProvider> _imageCache = {};

  late AnimationController _bellController;
  late Animation<double> _bellScale;

  @override
  void initState() {
    super.initState();

    _bellController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _bellScale = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _bellController, curve: Curves.elasticOut),
    );
    Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) {
        _bellController.forward(from: 0).then((_) {
          Future.delayed(const Duration(milliseconds: 200), () {
            if (mounted) _bellController.reverse();
          });
        });
      }
    });

    // Welcome Notice সাথে সাথে (প্রথম ফ্রেমেই)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !noticeShown) {
        noticeShown = true;
        _showWelcomeDialog();
      }
    });

    _loadEverything();
  }

  void _showWelcomeDialog() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => WelcomeNotice(onContinue: () {}),
        );
      }
    });
  }

  @override
  void dispose() {
    _bellController.dispose();
    _pageCtrl.dispose();
    super.dispose();
  }

  Future<void> _precacheImages() async {
    final urls = <String>{};
    for (final s in sliders) {
      final u = (s['media_url'] ?? '').toString();
      if (u.isNotEmpty) urls.add(u);
    }
    for (final sec in categories.values) {
      if (sec is List) {
        for (final c in sec) {
          final u = (c['image_url'] ?? '').toString();
          if (u.isNotEmpty) urls.add(u);
        }
      }
    }
    for (final url in urls) {
      if (!_imageCache.containsKey(url)) {
        try {
          final provider = NetworkImage(url);
          _imageCache[url] = provider;
          // ignore: use_build_context_synchronously
          await precacheImage(provider, context);
        } catch (_) {}
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _loadEverything() async {
    // প্রথমে API থেকে ডাটা আনি
    try {
      final results = await Future.wait([
        ApiClient.get("info.php"),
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
        final cat = homeRes['categories'];
        if (cat != null && cat is Map) {
          categories = {
            'BR': cat['BR'] ?? [],
            'SQUAD': cat['SQUAD'] ?? [],
            'LONEWOLF': cat['LONEWOLF'] ?? [],
            'HEADSHOT': cat['HEADSHOT'] ?? [],
            'SURVIVE': cat['SURVIVE'] ?? [],
          };
        }
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {});
    // Preload images quickly so cards show immediately
    _precacheImages();
  }

  // নীরবে রিফ্রেশ (কোনো মেসেজ নয়, ১ সেকেন্ডে)
  Future<void> _refresh() async {
    try {
      await _loadEverything();
    } catch (_) {}
    await Future.delayed(const Duration(milliseconds: 300));
  }

  void _copyId(String id) {
    Clipboard.setData(ClipboardData(text: id));
    UserMessage.show(context, "S2K TOUR ID copied", type: 'success');
  }

  // YouTube লিংক শনাক্ত করে সরাসরি খোলা
  Future<void> _openMedia(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;

    String finalUrl = trimmed;
    // YouTube watch?v= বা youtu.be → সরাসরি https://youtu.be/ID
    if (trimmed.contains('youtube.com/watch')) {
      try {
        final uri = Uri.parse(trimmed);
        final v = uri.queryParameters['v'];
        if (v != null && v.isNotEmpty) {
          finalUrl = 'https://youtu.be/$v';
        }
      } catch (_) {}
    }
    if (trimmed.contains('youtu.be/')) {
      finalUrl = trimmed;
    }

    final uri = Uri.tryParse(finalUrl);
    if (uri == null) {
      UserMessage.show(context, "Invalid link", type: 'error');
      return;
    }

    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) await launchUrl(uri, mode: LaunchMode.platformDefault);
    } catch (_) {
      UserMessage.show(context, "Cannot open link", type: 'error');
    }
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

  Future<void> _openNotifications() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
    _loadEverything();
  }

  String _formatBalance(dynamic raw) {
    final val = double.tryParse(raw.toString()) ?? 0;
    if (val == val.roundToDouble()) return val.toInt().toString();
    return val.toString();
  }

  @override
  Widget build(BuildContext context) {
    final s2kId = user?['s2k_id'] ?? ApiClient.s2kId ?? '#0';
    final username = user?['username'] ?? ApiClient.username ?? 'Player';
    final balance = _formatBalance(user?['balance'] ?? 0);

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: _currentTab == 1
            ? const _ProfileView()
            : RefreshIndicator(
          color: AppTheme.primary,
          backgroundColor: AppTheme.card,
          onRefresh: _refresh,
          child: Stack(
            children: [
              ListView(
                physics: const AlwaysScrollableScrollPhysics(),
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
                      GestureDetector(
                        onTap: _openNotifications,
                        child: ScaleTransition(
                          scale: _bellScale,
                          child: Stack(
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
                        ),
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

                  // Sliders (বড় হাইট ২০০)
                  if (sliders.isNotEmpty)
                    SizedBox(
                      height: 200,
                      child: PageView.builder(
                        controller: _pageCtrl,
                        itemCount: sliders.length,
                        onPageChanged: (i) => setState(() => _currentSlide = i),
                        itemBuilder: (_, i) {
                          final s = sliders[i];
                          final imgUrl = (s['media_url'] ?? '').toString();
                          final videoUrl = (s['video_url'] ?? '').toString();
                          return _SliderCard(
                            imgUrl: imgUrl,
                            videoUrl: videoUrl,
                            imageProvider: _imageCache[imgUrl],
                            onTap: () {
                              final target = videoUrl.isNotEmpty ? videoUrl : imgUrl;
                              _openMedia(target);
                            },
                          );
                        },
                      ),
                    )
                  else
                    Container(
                      height: 200,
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

                  if ((categories['BR'] ?? []).isNotEmpty) ...[
                    _sectionTitle("BR MATCH"),
                    const SizedBox(height: 12),
                    _categoryGrid(categories['BR'] ?? []),
                    const SizedBox(height: 22),
                  ],
                  if ((categories['SQUAD'] ?? []).isNotEmpty) ...[
                    _sectionTitle("SQUAD MATCHES"),
                    const SizedBox(height: 12),
                    _categoryGrid(categories['SQUAD'] ?? []),
                    const SizedBox(height: 22),
                  ],
                  if ((categories['LONEWOLF'] ?? []).isNotEmpty) ...[
                    _sectionTitle("LONEWOLF"),
                    const SizedBox(height: 12),
                    _categoryGrid(categories['LONEWOLF'] ?? []),
                    const SizedBox(height: 22),
                  ],
                  if ((categories['HEADSHOT'] ?? []).isNotEmpty) ...[
                    _sectionTitle("HEADSHOT"),
                    const SizedBox(height: 12),
                    _categoryGrid(categories['HEADSHOT'] ?? []),
                    const SizedBox(height: 22),
                  ],
                  if ((categories['SURVIVE'] ?? []).isNotEmpty) ...[
                    _sectionTitle("SURVIVE"),
                    const SizedBox(height: 12),
                    _categoryGrid(categories['SURVIVE'] ?? []),
                    const SizedBox(height: 22),
                  ],

                  const SizedBox(height: 80),
                ],
              ),

              // ভাসমান সাপোর্ট বাটন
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
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    final items = [
      {'icon': Icons.store, 'label': 'Store'},
      {'icon': Icons.bar_chart, 'label': 'Results'},
      {'icon': Icons.sports_esports, 'label': 'Play'},
      {'icon': Icons.emoji_events, 'label': 'My Matches'},
      {'icon': Icons.person, 'label': 'Profile'},
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0A0A0A),
        border: Border(top: BorderSide(color: Colors.white10)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: List.generate(items.length, (i) {
            final selected = _navIndex == i;
            return Expanded(
              child: InkWell(
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                onTap: () {
                  if (i == 4) {
                    Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const ProfileScreen()));
                  } else {
                    setState(() => _navIndex = i);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: selected ? 36 : 0,
                        height: 3,
                        decoration: BoxDecoration(
                          color: selected ? AppTheme.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 6),
                      AnimatedScale(
                        scale: selected ? 1.15 : 1.0,
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutBack,
                        child: Icon(
                          items[i]['icon'] as IconData,
                          color: selected ? AppTheme.primary : Colors.white54,
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: 2),
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 200),
                        style: TextStyle(
                          color: selected ? AppTheme.primary : Colors.white54,
                          fontSize: 10,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                        ),
                        child: Text(
                          items[i]['label'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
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
      itemBuilder: (_, i) => _AnimatedCategoryCard(
        category: list[i],
        imageProvider: _imageCache[(list[i]['image_url'] ?? '').toString()],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Slider Card — দ্রুত লোড + অ্যানিমেশন
// ─────────────────────────────────────────────
class _SliderCard extends StatefulWidget {
  final String imgUrl;
  final String videoUrl;
  final ImageProvider? imageProvider;
  final VoidCallback onTap;

  const _SliderCard({
    required this.imgUrl,
    required this.videoUrl,
    this.imageProvider,
    required this.onTap,
  });

  @override
  State<_SliderCard> createState() => _SliderCardState();
}

class _SliderCardState extends State<_SliderCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 110),
      lowerBound: 0.95,
      upperBound: 1.0,
      value: 1.0,
    );
    _scale = _ctrl;
  }

  void _onTapDown(_) => _ctrl.reverse();
  void _onTapUp(_) {
    _ctrl.forward();
    widget.onTap();
  }
  void _onTapCancel() => _ctrl.forward();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      behavior: HitTestBehavior.opaque,
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.primary.withOpacity(0.5)),
            color: const Color(0xFF071633),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              if (widget.imgUrl.isNotEmpty)
                Positioned.fill(
                  child: widget.imageProvider != null
                      ? Image(
                          image: widget.imageProvider!,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                        )
                      : Image.network(
                          widget.imgUrl,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          cacheWidth: 500,
                          loadingBuilder: (_, child, prog) => prog == null
                              ? child
                              : Container(
                                  color: const Color(0xFF0E1220),
                                  child: Center(
                                    child: SizedBox(
                                      width: 22, height: 22,
                                      child: CircularProgressIndicator(
                                          color: AppTheme.primary, strokeWidth: 2),
                                    ),
                                  ),
                                ),
                          errorBuilder: (_, __, ___) => const Center(
                              child: Icon(Icons.image_not_supported, color: Colors.white38)),
                        ),
                ),
              if (widget.videoUrl.isNotEmpty)
                Positioned(
                  right: 12, bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white54),
                    ),
                    child: const Icon(Icons.play_arrow, color: Colors.white, size: 22),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Category Card — দ্রুত লোড + অ্যানিমেশন
// ─────────────────────────────────────────────
class _AnimatedCategoryCard extends StatefulWidget {
  final Map<String, dynamic> category;
  final ImageProvider? imageProvider;
  const _AnimatedCategoryCard({required this.category, this.imageProvider});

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
    final imgUrl = (c['image_url'] ?? '').toString();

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
                  clipBehavior: Clip.antiAlias,
                  child: imgUrl.isNotEmpty
                      ? (widget.imageProvider != null
                          ? Image(image: widget.imageProvider!, fit: BoxFit.cover, gaplessPlayback: true)
                          : Image.network(
                              imgUrl,
                              fit: BoxFit.cover,
                              gaplessPlayback: true,
                              cacheWidth: 300,
                              loadingBuilder: (_, child, prog) => prog == null
                                  ? child
                                  : Container(
                                      color: AppTheme.card,
                                      child: Center(
                                        child: SizedBox(
                                          width: 22, height: 22,
                                          child: CircularProgressIndicator(
                                              color: AppTheme.primary, strokeWidth: 2),
                                        ),
                                      ),
                                    ),
                              errorBuilder: (_, __, ___) => _fallbackIcon(c['title'] ?? ''),
                            ))
                      : _fallbackIcon(c['title'] ?? ''),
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
                              c['subtitle'] ?? 'Matches Live',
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

  Widget _fallbackIcon(String title) {
    return Column(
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
    );
  }
}
