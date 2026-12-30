import 'package:flutter/material.dart';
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

class _AppPromotionScreenState extends State<AppPromotionScreen>
    with SingleTickerProviderStateMixin {
  int _tab = 0;
  final List<String> _tabs = ['Video Submission', 'Rewards & Rules', 'History'];

  String selectedPlatform = 'YouTube';
  final List<String> platforms = ['YouTube', 'TikTok', 'Facebook', 'Instagram', 'Other'];

  final TextEditingController urlCtrl = TextEditingController();
  final TextEditingController viewsCtrl = TextEditingController(text: '500');
  final TextEditingController likesCtrl = TextEditingController(text: '0');
  final TextEditingController commentsCtrl = TextEditingController(text: '0');

  // settings
  int dailyLimit = 2;
  int minViews = 500;
  double rateViews = 0.01;
  double bonusLikes = 0;
  double bonusComments = 0;
  bool allowYoutube = true;
  bool allowTiktok = true;
  bool allowFacebook = true;
  bool allowInstagram = true;
  bool allowOther = true;

  int usedToday = 0;
  double balance = 0;
  double winningBalance = 0;

  List<dynamic> history = [];
  bool loading = true;
  bool submitting = false;

  @override
  void initState() {
    super.initState();
    _loadInfo();
    _loadHistory();
  }

  @override
  void dispose() {
    urlCtrl.dispose();
    viewsCtrl.dispose();
    likesCtrl.dispose();
    commentsCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInfo() async {
    try {
      final res = await ApiClient.get("promo_info.php");
      if (res['status'] == 'success') {
        if (!mounted) return;
        final s = res['settings'] ?? {};
        setState(() {
          dailyLimit = int.tryParse("${s['daily_limit'] ?? 2}") ?? 2;
          minViews = int.tryParse("${s['min_views'] ?? 500}") ?? 500;
          rateViews = double.tryParse("${s['rate_views'] ?? 0.01}") ?? 0.01;
          bonusLikes = double.tryParse("${s['bonus_likes'] ?? 0}") ?? 0;
          bonusComments = double.tryParse("${s['bonus_comments'] ?? 0}") ?? 0;
          allowYoutube = "${s['allow_youtube']}" == '1';
          allowTiktok = "${s['allow_tiktok']}" == '1';
          allowFacebook = "${s['allow_facebook']}" == '1';
          allowInstagram = "${s['allow_instagram']}" == '1';
          allowOther = "${s['allow_other']}" == '1';
          usedToday = int.tryParse("${res['used_today'] ?? 0}") ?? 0;
          balance = double.tryParse("${res['balance'] ?? 0}") ?? 0;
          winningBalance = double.tryParse("${res['winning_balance'] ?? 0}") ?? 0;
          loading = false;
        });
      }
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  Future<void> _loadHistory() async {
    try {
      final res = await ApiClient.get("promo_history.php");
      if (res['status'] == 'success') {
        if (mounted) setState(() => history = res['data'] ?? []);
      }
    } catch (_) {}
  }

  double get _estimated {
    final v = double.tryParse(viewsCtrl.text) ?? 0;
    final l = double.tryParse(likesCtrl.text) ?? 0;
    final c = double.tryParse(commentsCtrl.text) ?? 0;
    return (v * rateViews) + (l * bonusLikes) + (c * bonusComments);
  }

  bool _platformAllowed(String name) {
    if (name == 'YouTube') return allowYoutube;
    if (name == 'TikTok') return allowTiktok;
    if (name == 'Facebook') return allowFacebook;
    if (name == 'Instagram') return allowInstagram;
    return allowOther;
  }

  Future<void> _submit() async {
    final url = urlCtrl.text.trim();
    final views = int.tryParse(viewsCtrl.text.trim()) ?? 0;
    final likes = int.tryParse(likesCtrl.text.trim()) ?? 0;
    final comments = int.tryParse(commentsCtrl.text.trim()) ?? 0;

    if (url.isEmpty) {
      UserMessage.show(context, "Video URL required", type: 'error');
      return;
    }
    if (views < minViews) {
      UserMessage.show(context, "Minimum views required: $minViews", type: 'error');
      return;
    }
    if (usedToday >= dailyLimit) {
      UserMessage.show(context, "Daily limit reached", type: 'error');
      return;
    }

    setState(() => submitting = true);
    try {
      final res = await ApiClient.post("promo_submit.php", {
        "platform": selectedPlatform,
        "video_url": url,
        "views": views,
        "likes": likes,
        "comments": comments,
      });
      if (res['status'] == 'success') {
        if (mounted) {
          UserMessage.show(context, "Video submitted for review", type: 'success');
          urlCtrl.clear();
          likesCtrl.text = '0';
          commentsCtrl.text = '0';
          viewsCtrl.text = '$minViews';
          await _loadInfo();
          await _loadHistory();
        }
      } else {
        if (mounted) UserMessage.show(context, (res['message'] ?? "Failed").toString(), type: 'error');
      }
    } catch (_) {
      if (mounted) UserMessage.show(context, "Network error", type: 'error');
    }
    if (mounted) setState(() => submitting = false);
  }

  void _pasteUrl() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) {
      urlCtrl.text = data!.text!.trim();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF05070F),
      body: SafeArea(
        child: loading
            ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
            : Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF111726),
                              shape: BoxShape.circle,
                              border: Border.all(color: AppTheme.primary.withOpacity(0.4)),
                            ),
                            child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            "VIDEO PROMOTION",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0A1025),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFFF4D8D).withOpacity(0.6)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.account_balance_wallet, color: Colors.yellow, size: 15),
                              const SizedBox(width: 6),
                              Text(
                                "৳ ${(balance + winningBalance).toStringAsFixed(0)}",
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Tabs
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0E1322),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.primary.withOpacity(0.4)),
                      ),
                      child: Row(
                        children: [
                          _tabBtn("Video Submit", 0),
                          _tabBtn("Rewards & Rules", 1),
                          _tabBtn("History", 2),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Expanded(
                    child: _tab == 0
                        ? _buildSubmitTab()
                        : _tab == 1
                            ? _buildRulesTab()
                            : _buildHistoryTab(),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _tabBtn(String label, int idx) {
    final active = _tab == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = idx),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? const Color(0xFFFF4D8D) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : Colors.white60,
              fontWeight: active ? FontWeight.bold : FontWeight.normal,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubmitTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Daily limit
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF0B0F1C),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.primary.withOpacity(0.4)),
          ),
          child: Row(
            children: [
              const Icon(Icons.timer, color: Color(0xFFFFC107), size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "Daily Limit: $usedToday/$dailyLimit",
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B5D3B),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  "${(dailyLimit - usedToday).clamp(0, dailyLimit)} remaining today",
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Platform selector
        const Text("Select Platform", style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: platforms.map((p) {
            final allowed = _platformAllowed(p);
            final active = selectedPlatform == p && allowed;
            return GestureDetector(
              onTap: allowed ? () => setState(() => selectedPlatform = p) : null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: active ? const Color(0xFFFF4D8D) : const Color(0xFF0B0F1C),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: active ? const Color(0xFFFF4D8D) : Colors.white12,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_platformIcon(p), color: active ? Colors.white : Colors.white70, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      p,
                      style: TextStyle(
                        color: allowed ? (active ? Colors.white : Colors.white70) : Colors.white24,
                        fontWeight: active ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 20),

        // Video URL
        const Text("Video Link / URL", style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF0B0F1C),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.primary.withOpacity(0.4)),
          ),
          child: Row(
            children: [
              const Icon(Icons.link, color: Colors.white54, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: urlCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: "https://youtu.be/... or video link",
                    hintStyle: TextStyle(color: Colors.white38),
                    border: InputBorder.none,
                  ),
                ),
              ),
              GestureDetector(
                onTap: _pasteUrl,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111726),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: const Text("Paste", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Stats
        const Text("Current Video Statistics", style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _statField(
                "Views (Min $minViews)",
                Icons.visibility,
                viewsCtrl,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statField("Likes", Icons.thumb_up, likesCtrl),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statField("Comments", Icons.comment, commentsCtrl),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Estimated payout card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF0B0F1C),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFFFC107).withOpacity(0.5)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFFC107).withOpacity(0.15),
                blurRadius: 20,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.monetization_on, color: Color(0xFFFFC107), size: 24),
                  const SizedBox(width: 8),
                  const Text(
                    "Estimated Payout",
                    style: TextStyle(color: Color(0xFFFFC107), fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const Spacer(),
                  Text(
                    "৳${_estimated.toStringAsFixed(1)}",
                    style: const TextStyle(color: Color(0xFFFFC107), fontWeight: FontWeight.bold, fontSize: 24),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _payoutBox("Views Rate", "+৳${(double.tryParse(viewsCtrl.text) ?? 0) * rateViews}")),
                  const SizedBox(width: 8),
                  Expanded(child: _payoutBox("Likes Bonus", "+৳${(double.tryParse(likesCtrl.text) ?? 0) * bonusLikes}")),
                  const SizedBox(width: 8),
                  Expanded(child: _payoutBox("Comments Bonus", "+৳${(double.tryParse(commentsCtrl.text) ?? 0) * bonusComments}")),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Submit button
        SizedBox(
          height: 56,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF4D8D),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 6,
              shadowColor: const Color(0xFFFF4D8D).withOpacity(0.5),
            ),
            onPressed: submitting ? null : _submit,
            icon: submitting
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.send),
            label: const Text(
              "Submit for Review",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildRulesTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF0B0F1C),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.primary.withOpacity(0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Rewards",
                  style: TextStyle(color: Color(0xFFFFC107), fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              _ruleRow("Rate per View", "৳$rateViews"),
              _ruleRow("Bonus per Like", "৳$bonusLikes"),
              _ruleRow("Bonus per Comment", "৳$bonusComments"),
              _ruleRow("Minimum Views", "$minViews"),
              _ruleRow("Daily Limit", "$dailyLimit videos"),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF0B0F1C),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.primary.withOpacity(0.4)),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Rules", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              SizedBox(height: 10),
              Text("1. Upload video on any listed platform with minimum required views.",
                  style: TextStyle(color: Colors.white70, height: 1.8)),
              Text("2. Paste the video URL and enter the current stats.",
                  style: TextStyle(color: Colors.white70, height: 1.8)),
              Text("3. Submit for review. Admin will verify and approve.",
                  style: TextStyle(color: Colors.white70, height: 1.8)),
              Text("4. Approved amount will be added to your winning balance.",
                  style: TextStyle(color: Colors.white70, height: 1.8)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _ruleRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildHistoryTab() {
    if (history.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.video_library_outlined, color: Colors.white24, size: 60),
            SizedBox(height: 12),
            Text("No submission history", style: TextStyle(color: Colors.white54)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      color: AppTheme.primary,
      onRefresh: _loadHistory,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: history.length,
        itemBuilder: (_, i) {
          final h = history[i];
          final status = (h['status'] ?? '').toString().toLowerCase();
          Color color = Colors.orange;
          if (status == 'approved') color = Colors.greenAccent;
          if (status == 'rejected') color = Colors.redAccent;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0B0F1C),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color.withOpacity(0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(_platformIcon(h['platform'] ?? 'Other'), color: Colors.white70, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "${h['platform']}",
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: color),
                      ),
                      child: Text(
                        status.toUpperCase(),
                        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text("Views: ${h['views']} • Likes: ${h['likes']} • Comments: ${h['comments']}",
                    style: const TextStyle(color: Colors.white54, fontSize: 12)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.monetization_on, color: Color(0xFFFFC107), size: 16),
                    const SizedBox(width: 4),
                    Text(
                      "৳${h['estimated_amount']}",
                      style: const TextStyle(color: Color(0xFFFFC107), fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    Text("${h['created_at']}", style: const TextStyle(color: Colors.white38, fontSize: 11)),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _statField(String label, IconData icon, TextEditingController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.white54, size: 14),
            const SizedBox(width: 4),
            Flexible(child: Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11), overflow: TextOverflow.ellipsis)),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => setState(() {}),
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFF0B0F1C),
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppTheme.primary.withOpacity(0.4)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppTheme.primary, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }

  Widget _payoutBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF060913),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 9)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
        ],
      ),
    );
  }

  IconData _platformIcon(String p) {
    if (p == 'YouTube') return Icons.play_circle;
    if (p == 'TikTok') return Icons.music_note;
    if (p == 'Facebook') return Icons.facebook;
    if (p == 'Instagram') return Icons.camera_alt;
    return Icons.public;
  }
}
