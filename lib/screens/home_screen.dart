import 'wallet_screen.dart';
import 'developer_profile_screen.dart';
import 'app_promotion_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:math' as math;
import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../core/api_client.dart';
import '../core/user_message.dart';
import 'welcome_notice.dart';
import 'notifications_screen.dart';
import 'matches_list_screen.dart';
import 'match_rules_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  bool _firstLoadDone = false;
  Map<String, dynamic>? user;
  static Map<String, dynamic>? _cachedUser;
  static List<dynamic>? _cachedSliders;
  static Map<String, dynamic>? _cachedCategories;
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
  int _currentTab = 0;
  final GlobalKey<_ProfileViewState> _profileKey = GlobalKey<_ProfileViewState>();
  final GlobalKey<_MyMatchesViewState> _myMatchesKey = GlobalKey<_MyMatchesViewState>();
  int _currentSlide = 0;
  final PageController _pageCtrl = PageController();
  final Map<String, ImageProvider> _imageCache = {};
  Timer? _sliderTimer;
  Timer? _balanceTimer;

  late AnimationController _bellController;
  late Animation<double> _bellScale;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _bellController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _bellScale = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _bellController, curve: Curves.elasticOut),
    );
    _balanceTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      try {
        final res = await ApiClient.get("info.php");
        if (res['status'] == 'success' && res['user'] != null) {
          if (mounted) setState(() {
            user = res['user'];
            dynamic u = res['unread_notifications'] ?? res['unread'] ?? res['unread_count'] ?? res['notification_count'];
            if (u == null && res['user'] is Map) {
              u = res['user']['unread_notifications'] ?? res['user']['unread'];
            }
            unread = int.tryParse('$u') ?? unread;
          });
        }
      } catch (_) {}
    });
    _sliderTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted && sliders.length > 1 && _pageCtrl.hasClients) {
        final next = (_currentSlide + 1) % sliders.length;
        _pageCtrl.animateToPage(
          next,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      }
    });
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

    // Start API calls immediately for faster load
    Future.microtask(() async {
      await _loadEverything();
      await _checkBanStatus();
    });
  }

  Future<void> _checkBanStatus() async {
    try {
      final res = await ApiClient.get("check_ban.php");
      if (res['status'] == 'success' && res['is_banned'] == 1) {
        if (mounted) _showBanDialog(res['ban_reason'] ?? '', res['ban_until']);
      }
    } catch (_) {}
  }

  void _showBanDialog(String reason, String? banUntil) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _BanDialog(
        reason: reason,
        banUntil: banUntil,
        onExit: () async {
          await ApiClient.logout();
          if (mounted) {
            Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
          }
        },
      ),
    );
  }

  void _showWelcomeDialog() {
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => WelcomeNotice(onContinue: () {}),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sliderTimer?.cancel();
    _balanceTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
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
        ApiClient.get("profile_info.php"),
      ]);

      final infoRes = results[0];
      final homeRes = results[1];
      final profileRes = results[2];

      if (infoRes['status'] == 'success' || infoRes['success'] == true) {
        user = infoRes['user'] ?? infoRes['data'];
        dynamic u = infoRes['unread_notifications'] ?? infoRes['unread'] ?? infoRes['unread_count'] ?? infoRes['notification_count'];
        if (u == null && infoRes['user'] is Map) {
          u = infoRes['user']['unread_notifications'] ?? infoRes['user']['unread'];
        }
        unread = int.tryParse('$u') ?? 0;
        if (infoRes['welcome_notice'] != null) {
          AppTheme.applyWelcome(infoRes['welcome_notice']);
        }
      }

      // Merge balance + winning_balance from profile_info.php
      if (profileRes['status'] == 'success' && profileRes['user'] != null) {
        final pUser = Map<String, dynamic>.from(profileRes['user']);
        if (user == null) {
          user = pUser;
        } else {
          user!['balance'] = pUser['balance'] ?? user!['balance'] ?? 0;
          user!['winning_balance'] = pUser['winning_balance'] ?? user!['winning_balance'] ?? 0;
          if ((user!['avatar_url'] ?? '').toString().isEmpty) {
            user!['avatar_url'] = pUser['avatar_url'] ?? '';
          }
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

    _cachedUser = user;
    _cachedSliders = sliders;
    _cachedCategories = categories;
    _savePrefsCache();
    if (!mounted) return;
    setState(() {});
    // Preload images only on first load (avoid re-caching on refresh)
    if (!_firstLoadDone) {
      _firstLoadDone = true;
      _precacheImages();
      _prefetchMatchLists();
    }
  }

  // Pre-fetch match list for each category and cache in SharedPreferences
  Future<void> _prefetchMatchLists() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // gather all categories from current data
      final List<dynamic> allCats = [];
      categories.forEach((k, v) {
        if (v is List) allCats.addAll(v);
      });
      for (final c in allCats) {
        final cid = int.tryParse('${c['id']}') ?? 0;
        if (cid <= 0) continue;
        try {
          final res = await ApiClient.get("matches_list.php?category_id=$cid");
          if (res['status'] == 'success') {
            await prefs.setString("cache_matches_cat_$cid", jsonEncode(res['data'] ?? []));
          }
        } catch (_) {}
      }
    } catch (_) {}
  }

  @override
  

  // নীরবে রিফ্রেশ (কোনো মেসেজ নয়, ১ সেকেন্ডে)
  Future<void> _refresh() async {
    try {
      await _loadEverything();
    } catch (_) {}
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
    _refresh();
    if (mounted) setState(() => unread = 0);
    try {
      final infoRes = await ApiClient.get("info.php");
      dynamic u = infoRes['unread_notifications'] ?? infoRes['unread'] ?? infoRes['unread_count'];
      if (u == null && infoRes['user'] is Map) {
        u = infoRes['user']['unread_notifications'] ?? infoRes['user']['unread'];
      }
      final v = int.tryParse('$u') ?? 0;
      if (v > 0 && mounted) setState(() => unread = v);
    } catch (_) {}
    WidgetsBinding.instance.addObserver(this);
    _restoreCache();
    _restorePrefsCache();
    Future.microtask(() {
      _loadEverything();
      ApiClient.preloadHomeData();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadEverything();
    }
  }

  void _restoreCache() {
    if (_cachedUser != null) user = _cachedUser;
    if (_cachedSliders != null) sliders = _cachedSliders!;
    if (_cachedCategories != null) categories = _cachedCategories!;
  }

  Future<void> _restorePrefsCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString('cache_user');
      final slidersJson = prefs.getString('cache_sliders');
      final catsJson = prefs.getString('cache_categories');
      if (userJson != null) user = jsonDecode(userJson);
      if (slidersJson != null) sliders = jsonDecode(slidersJson);
      if (catsJson != null) categories = jsonDecode(catsJson);
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _savePrefsCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (user != null) await prefs.setString('cache_user', jsonEncode(user));
      await prefs.setString('cache_sliders', jsonEncode(sliders));
      await prefs.setString('cache_categories', jsonEncode(categories));
    } catch (_) {}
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
    final balance = _formatBalance(
      (double.tryParse("${user?['balance'] ?? 0}") ?? 0) +
      (double.tryParse("${user?['winning_balance'] ?? 0}") ?? 0),
    );

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: IndexedStack(
          index: _currentTab,
          children: [
            RefreshIndicator(
          color: AppTheme.primary,
          backgroundColor: AppTheme.card,
          onRefresh: _refresh,
          child: Stack(
            children: [
              ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                cacheExtent: 1000,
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
                            clipBehavior: Clip.none,
                            children: [
                              const Icon(Icons.notifications, size: 20, color: Color(0xFFFF4D8D)),
                              if (unread > 0)
                                Positioned(
                                  right: -5,
                                  top: -5,
                                  child: Container(
                                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: Colors.redAccent,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 1.2),
                                    ),
                                    child: Text(
                                      unread > 99 ? "99+" : "$unread",
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                        height: 1.0,
                                      ),
                                    ),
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
                        color: const Color(0xFF0A0E14),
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

                  const SizedBox(height: 8),
                ],
              ),

              // ভাসমান সাপোর্ট বাটন
              Positioned(
                right: 16,
                bottom: 16,
                child: _FloatingSupportButton(
                  onTap: _openSupport,
                ),
              ),
            ],
          ),
        ),
            _ProfileView(key: _profileKey),
            _MyMatchesView(key: _myMatchesKey),
          ],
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
                    setState(() {
                      _navIndex = i;
                      _currentTab = 1;
                    });
                    _profileKey.currentState?.reloadProfile();
                  } else if (i == 3) {
                    setState(() {
                      _navIndex = i;
                      _currentTab = 2;
                    });
                    _myMatchesKey.currentState?.reloadMyMatches();
                  } else if (i == 2) {
                    setState(() {
                      _navIndex = i;
                      _currentTab = 0;
                    });
                    _refresh();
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
      itemBuilder: (_, i) {
        final cat = list[i] as Map<String, dynamic>;
        return _AnimatedCategoryCard(
          category: cat,
          imageProvider: _imageCache[(cat['image_url'] ?? '').toString()],
          onTap: () {
            final cid = int.tryParse('${cat['id'] ?? 0}') ?? 0;
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MatchesListScreen(
                  categoryId: cid,
                  categoryTitle: '${cat['title'] ?? ''}',
                ),
              ),
            );
          },
        );
      },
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
            color: const Color(0xFF0A0E14),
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
                      : CachedNetworkImage(
                          imageUrl: widget.imgUrl,
                          fadeInDuration: Duration.zero,
                          fadeOutDuration: Duration.zero,
                          fit: BoxFit.cover,
                          memCacheWidth: 500,
                          placeholder: (_, __) => Container(
                            color: Colors.black,
                            child: const Center(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white38,
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          ),
                          errorWidget: (_, __, ___) => const Center(
                              child: Icon(Icons.image_not_supported, color: Colors.white38)),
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
  final VoidCallback? onTap;
  const _AnimatedCategoryCard({required this.category, this.imageProvider, this.onTap});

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
      onTapUp: (_) {
        _onTapUp(_);
        widget.onTap?.call();
      },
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
                    color: Color(0xFF0A0E14),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: imgUrl.isNotEmpty
                      ? (widget.imageProvider != null
                          ? Image(image: widget.imageProvider!, fit: BoxFit.cover, gaplessPlayback: true)
                          : CachedNetworkImage(
                              imageUrl: imgUrl,
                              fadeInDuration: Duration.zero,
                          fadeOutDuration: Duration.zero,
                              fit: BoxFit.cover,
                              memCacheWidth: 300,
                              placeholder: (_, __) => Container(
                                color: Colors.black,
                                child: const Center(
                                  child: SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      color: Colors.white38,
                                      strokeWidth: 2,
                                    ),
                                  ),
                                ),
                              ),
                              errorWidget: (_, __, ___) => _fallbackIcon(c['title'] ?? ''),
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
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(c['title'] ?? '',
                            maxLines: 1,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.circle, color: Colors.greenAccent, size: 8),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              (c['match_count'] != null && int.tryParse('${c['match_count']}') != null)
                                  ? '${c['match_count']} Matches Live'
                                  : (c['subtitle'] ?? 'Matches Live'),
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


class _ProfileView extends StatefulWidget {
  const _ProfileView({super.key});

  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic>? user;
  static Map<String, dynamic>? _cachedUser;
  static List<dynamic>? _cachedSliders;
  static Map<String, dynamic>? _cachedCategories;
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

  Future<void> reloadProfile() async {
    await _loadProfileFast();
  }

  Future<void> _loadProfileFast() async {
    try {
      final res = await ApiClient.get("profile_info.php");
      if (res['status'] == 'success') {
        setState(() {
          user = res['user'];
          totalMatches = res['total_matches'] ?? 0;
          totalWon = double.tryParse("${res['total_won'] ?? 0}") ?? 0;
        });
      }
    } catch (_) {}
    if (mounted && loading) setState(() => loading = false);
  }

  String _formatNumber(dynamic raw) {
    final val = double.tryParse(raw.toString()) ?? 0;
    if (val == val.roundToDouble()) return val.toInt().toString();
    return val.toStringAsFixed(2);
  }

  int _daysLeftForAvatar() {
    final last = user?['last_avatar_change'];
    if (last == null || last.toString().isEmpty) return 0;
    try {
      final lastDate = DateTime.parse(last.toString());
      final now = DateTime.now();
      if (lastDate.year == now.year && lastDate.month == now.month) {
        // same month -> wait until next month
        final nextMonth = DateTime(now.year, now.month + 1, 1);
        return nextMonth.difference(now).inDays;
      }
      return 0;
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
              const Text("Limit Reached",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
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
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
          if (msg.toLowerCase().contains("30 days") || msg.toLowerCase().contains("limit")) {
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
    final balance = _formatNumber((double.tryParse("${user?['balance'] ?? 0}") ?? 0) + (double.tryParse("${user?['winning_balance'] ?? 0}") ?? 0));
    final avatarUrl = user?['avatar_url'] ?? '';

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: RefreshIndicator(
        color: AppTheme.primary,
        backgroundColor: AppTheme.card,
        onRefresh: () async {
          await _loadProfileFast();
          await Future.delayed(const Duration(milliseconds: 300));
        },
        child: Stack(
          children: [
            ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              children: [
                const SizedBox(height: 30),
                Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 130, height: 130,
                        child: RotationTransition(
                          turns: _rotationController,
                          child: CustomPaint(painter: _DashedCirclePainter(color: AppTheme.primary)),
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
                              spreadRadius: 3,
                            ),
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
                Center(
                  child: Text(username,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
                const SizedBox(height: 4),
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
                Row(
                  children: [
                    Expanded(child: _statBox("$totalMatches", "TOTAL MATCHES")),
                    const SizedBox(width: 10),
                    Expanded(child: _statBox(balance, "BDT\nBALANCE", highlight: true)),
                    const SizedBox(width: 10),
                    Expanded(child: _statBox(_formatNumber(totalWon), "TOTAL WON")),
                  ],
                ),
                const SizedBox(height: 22),
                _animatedMenuTile(Icons.wallet, "Wallet", () async {
                  await Navigator.push(
                  context,
                  PageRouteBuilder(
                    transitionDuration: const Duration(milliseconds: 200),
                    pageBuilder: (_, __, ___) => const WalletScreen(),
                    transitionsBuilder: (_, animation, __, child) =>
                        FadeTransition(opacity: animation, child: child),
                  ),
                );
                  _loadProfileFast();
                }),
                _animatedMenuTile(Icons.menu_book, "All Rules", () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const MatchRulesScreen()));
                }),
                _animatedMenuTile(Icons.casino, "Daily Spin", () {}),
                _animatedMenuTile(Icons.bar_chart, "Leaderboard", () {}),
                _animatedMenuTile(Icons.campaign, "App Promotion", () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const AppPromotionScreen()));
                }),
                _animatedMenuTile(Icons.code, "Developer Profile", () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const DeveloperProfileScreen()));
                }),
                const SizedBox(height: 22),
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
                const SizedBox(height: 80),
              ],
            ),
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
    if (_localImage != null) return Image.file(_localImage!, fit: BoxFit.cover);
    if (avatarUrl.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: avatarUrl,
        fadeInDuration: Duration.zero,
                          fadeOutDuration: Duration.zero,
        fit: BoxFit.cover,
        placeholder: (_, __) => Image.asset(AppTheme.logoAsset, fit: BoxFit.cover),
        errorWidget: (_, __, ___) => Image.asset(AppTheme.logoAsset, fit: BoxFit.cover),
      );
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

  Widget _animatedMenuTile(IconData icon, String title, VoidCallback onTap) {
    return _MenuTileAnimated(icon: icon, title: title, onTap: onTap);
  }
}

class _MenuTileAnimated extends StatefulWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  const _MenuTileAnimated({required this.icon, required this.title, required this.onTap});

  @override
  State<_MenuTileAnimated> createState() => _MenuTileAnimatedState();
}

class _MenuTileAnimatedState extends State<_MenuTileAnimated>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _bounce;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _bounce = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
    );
  }

  void _onTap() {
    _ctrl.forward(from: 0).then((_) {
      _ctrl.reverse();
    });
    widget.onTap();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: AnimatedBuilder(
        animation: _bounce,
        builder: (_, child) {
          final scale = 1.0 - (_bounce.value * 0.06);
          final translateY = _bounce.value * 5;
          return Transform.translate(
            offset: Offset(0, translateY),
            child: Transform.scale(
              scale: scale,
              child: child,
            ),
          );
        },
        child: Container(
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
              child: Icon(widget.icon, color: AppTheme.primary, size: 20),
            ),
            title: Text(widget.title,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
            trailing: const Icon(Icons.chevron_right, color: Colors.white54),
            onTap: widget.onTap,
          ),
        ),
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


class _BanDialog extends StatefulWidget {
  final String reason;
  final String? banUntil;
  final VoidCallback onExit;

  const _BanDialog({required this.reason, this.banUntil, required this.onExit});

  @override
  State<_BanDialog> createState() => _BanDialogState();
}

class _BanDialogState extends State<_BanDialog>
    with TickerProviderStateMixin {
  Timer? _timer;
  Duration _remaining = Duration.zero;

  late AnimationController _pulseCtrl;
  late AnimationController _fadeCtrl;

  @override
  void initState() {
    super.initState();

    // Pulse animation for icon glow
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    // Fade-in animation
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    )..forward();

    // Start countdown if temporary ban
    if (widget.banUntil != null && widget.banUntil!.isNotEmpty) {
      final until = DateTime.tryParse(widget.banUntil!)?.toLocal();
      if (until != null) {
        final diff = until.difference(DateTime.now());
        if (!diff.isNegative) {
          _remaining = diff;
          _timer = Timer.periodic(const Duration(seconds: 1), (_) {
            if (!mounted) return;
            final rem = until.difference(DateTime.now());
            if (rem.isNegative) {
              _timer?.cancel();
              setState(() => _remaining = Duration.zero);
              if (Navigator.canPop(context)) Navigator.of(context).pop();
            } else {
              setState(() => _remaining = rem);
            }
          });
        }
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  String _fmtDuration(Duration d) {
    if (d.inDays > 0) {
      return "${d.inDays}d ${d.inHours % 24}h ${d.inMinutes % 60}m";
    } else if (d.inHours > 0) {
      return "${d.inHours}h ${d.inMinutes % 60}m ${d.inSeconds % 60}s";
    } else if (d.inMinutes > 0) {
      return "${d.inMinutes}m ${d.inSeconds % 60}s";
    }
    return "${d.inSeconds}s";
  }

  @override
  Widget build(BuildContext context) {
    final isTemp = widget.banUntil != null && widget.banUntil!.isNotEmpty;

    return FadeTransition(
      opacity: _fadeCtrl,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              colors: [Color(0xFF0D1226), Color(0xFF060912)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: AppTheme.primary.withOpacity(0.5),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withOpacity(0.35),
                blurRadius: 30,
                spreadRadius: 2,
              ),
              BoxShadow(
                color: Colors.redAccent.withOpacity(0.15),
                blurRadius: 20,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Animated ban icon with glow
                AnimatedBuilder(
                  animation: _pulseCtrl,
                  builder: (_, __) {
                    final glow = 0.3 + (_pulseCtrl.value * 0.5);
                    final scale = 1.0 + (_pulseCtrl.value * 0.06);
                    return Transform.scale(
                      scale: scale,
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              Colors.redAccent.withOpacity(glow * 0.5),
                              Colors.redAccent.withOpacity(0.08),
                            ],
                          ),
                          border: Border.all(
                            color: Colors.redAccent.withOpacity(glow),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.redAccent.withOpacity(glow * 0.6),
                              blurRadius: 24,
                              spreadRadius: 3,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.block,
                          color: Colors.redAccent,
                          size: 46,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),

                // Title
                Text(
                  isTemp ? "Account Temporarily Banned" : "Account Banned",
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),

                // Reason box
                if (widget.reason.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A0F1F),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.info_outline, color: Colors.white54, size: 14),
                            SizedBox(width: 6),
                            Text(
                              "Reason",
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 11,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.reason,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),

                // Countdown box (temporary ban)
                if (isTemp)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.primary.withOpacity(0.4)),
                    ),
                    child: Column(
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.timer, color: Colors.white54, size: 14),
                            SizedBox(width: 6),
                            Text(
                              "Time Remaining",
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 11,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _fmtDuration(_remaining),
                          style: TextStyle(
                            color: AppTheme.primary,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 14),

                // Info text
                const Text(
                  "You cannot access the app right now.\nPlease contact support if you think this is a mistake.",
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 22),

                // OK button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      elevation: 6,
                      shadowColor: AppTheme.primary.withOpacity(0.6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: widget.onExit,
                    icon: const Icon(Icons.exit_to_app, size: 20),
                    label: const Text(
                      "OK",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Floating Support Button with gentle bounce
// ─────────────────────────────────────────────

class _FloatingSupportButtonState extends State<_FloatingSupportButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: -5, end: 5).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, child) {
        return Transform.translate(
          offset: Offset(0, _anim.value),
          child: child,
        );
      },
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          width: 56,
          height: 56,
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
    );
  }
}

class _FloatingSupportButton extends StatefulWidget {
  final VoidCallback onTap;
  const _FloatingSupportButton({required this.onTap});

  @override
  State<_FloatingSupportButton> createState() => _FloatingSupportButtonState();

// ─────────────────────────────────────────────
// My Matches View
// ─────────────────────────────────────────────


}

class _MyMatchesView extends StatefulWidget {
  const _MyMatchesView({super.key});

  @override
  State<_MyMatchesView> createState() => _MyMatchesViewState();
}

class _MyMatchesViewState extends State<_MyMatchesView> {
  List<dynamic> matches = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    reloadMyMatches();
  }

  Future<void> reloadMyMatches() async {
    if (mounted) setState(() => loading = true);
    try {
      final res = await ApiClient.get("my_matches.php");
      if (res['status'] == 'success') {
        matches = res['data'] ?? [];
      }
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  String _formatDate(String raw) {
    try {
      final dt = DateTime.parse(raw.replaceAll(' ', 'T'));
      const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return "${dt.day} ${months[dt.month - 1]} ${dt.year}";
    } catch (_) {
      return raw;
    }
  }

  String _formatTime(String raw) {
    try {
      final dt = DateTime.parse(raw.replaceAll(' ', 'T'));
      final h24 = dt.hour;
      final ampm = h24 >= 12 ? 'PM' : 'AM';
      final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
      final mm = dt.minute.toString().padLeft(2, '0');
      return "$h12:$mm $ampm";
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Center(child: CircularProgressIndicator(color: AppTheme.primary));
    }
    if (matches.isEmpty) {
      return const Center(
        child: Text("No matches joined yet", style: TextStyle(color: Colors.white54)),
      );
    }
    return RefreshIndicator(
      color: AppTheme.primary,
      backgroundColor: AppTheme.card,
      onRefresh: reloadMyMatches,
      child: ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: matches.length,
        itemBuilder: (_, i) => _buildMatchCard(matches[i]),
      ),
    );
  }

  Widget _buildMatchCard(dynamic m) {
    final title = "${m['title'] ?? ''}";
    final categoryTitle = "${m['category_title'] ?? m['match_type'] ?? ''}";
    final matchDate = "${m['match_date'] ?? ''}";
    final joinedAt = "${m['joined_at'] ?? ''}";
    final entryFee = double.tryParse("${m['entry_fee'] ?? 0}") ?? 0;
    final prizeWon = double.tryParse("${m['prize_won'] ?? 0}") ?? 0;
    final matchId = m['tournament_id'] ?? 0;
    final roomId = "${m['room_id'] ?? ''}";
    final roomPass = "${m['room_password'] ?? ''}";

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.primary.withOpacity(0.6), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15, height: 1.4),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.greenAccent.withOpacity(0.5)),
                ),
                child: Text(
                  categoryTitle,
                  style: const TextStyle(color: Colors.greenAccent, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("MATCH START TIME", style: TextStyle(color: Colors.white54, fontSize: 10, letterSpacing: 0.5)),
                    const SizedBox(height: 4),
                    Text(_formatDate(matchDate), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    Text(_formatTime(matchDate), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text("JOINED", style: TextStyle(color: Colors.white54, fontSize: 10, letterSpacing: 0.5)),
                    const SizedBox(height: 4),
                    Text(_formatDate(joinedAt), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    Text(_formatTime(joinedAt), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("ENTRY FEE", style: TextStyle(color: Colors.white54, fontSize: 10, letterSpacing: 0.5)),
                    const SizedBox(height: 4),
                    Text("${entryFee.toStringAsFixed(0)} TK", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text("WON AMOUNT", style: TextStyle(color: Colors.white54, fontSize: 10, letterSpacing: 0.5)),
                    const SizedBox(height: 4),
                    Text("${prizeWon.toStringAsFixed(0)} TK", style: const TextStyle(color: Colors.lightBlueAccent, fontWeight: FontWeight.bold, fontSize: 14)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF0A0E14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Text("Match ID", style: TextStyle(color: Colors.white54, fontSize: 13)),
                const Spacer(),
                Text("#$matchId", style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold, fontSize: 14)),
              ],
            ),
          ),
          if (roomId.isNotEmpty || roomPass.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF0A0E14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.primary.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("ROOM INFORMATION", style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 0.8)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _roomBox("Room ID", roomId)),
                      const SizedBox(width: 10),
                      Expanded(child: _roomBox("Password", roomPass)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _roomBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF141C26),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                const SizedBox(height: 4),
                Text(
                  value.isEmpty ? "N/A" : value,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: value.isEmpty
                ? null
                : () {
                    Clipboard.setData(ClipboardData(text: value));
                    UserMessage.show(context, "$label copied", type: 'success');
                  },
            icon: const Icon(Icons.copy, color: Colors.blueAccent, size: 18),
          ),
        ],
      ),
    );
  }
}
