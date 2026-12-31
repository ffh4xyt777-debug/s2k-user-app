import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/match_model.dart';
import 'match_join_flow_screen.dart';
import 'match_details_screen.dart';

class MatchesListScreen extends StatefulWidget {
  final int categoryId;
  final String categoryTitle;
  const MatchesListScreen({super.key, required this.categoryId, required this.categoryTitle});

  @override
  State<MatchesListScreen> createState() => _MatchesListScreenState();
}

class _MatchesListScreenState extends State<MatchesListScreen> {
  List<MatchModel> list = [];
  bool loading = true;
  Timer? _tickTimer;

  @override
  void initState() {
    super.initState();
    _load();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final res = await ApiClient.get("matches_list.php?category_id=${widget.categoryId}");
      if (res['status'] == 'success') {
        list = (res['data'] ?? []).map<MatchModel>((e) => MatchModel.fromJson(e)).toList();
      }
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  String _countdown(String dateStr) {
    try {
      final dt = DateTime.parse(dateStr.replaceAll(' ', 'T'));
      final diff = dt.difference(DateTime.now());
      if (diff.isNegative) return "Match Started";
      final d = diff.inDays;
      final h = diff.inHours % 24;
      final m = diff.inMinutes % 60;
      final s = diff.inSeconds % 60;
      if (d > 0) return "$d Day $h Hour $m Minute";
      return "$h Hour $m Minute $s Second";
    } catch (_) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        title: Text(widget.categoryTitle, style: const TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : list.isEmpty
              ? const Center(child: Text("No matches available", style: TextStyle(color: Colors.white54)))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppTheme.primary,
                  backgroundColor: AppTheme.card,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: list.length,
                    itemBuilder: (_, i) => _buildMatchCard(list[i]),
                  ),
                ),
    );
  }

  Widget _buildMatchCard(MatchModel m) {
    final progress = m.totalSlots > 0 ? (m.joinedCount / m.totalSlots).clamp(0.0, 1.0) : 0.0;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF0E131B),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.primary.withOpacity(0.35), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.primary.withOpacity(0.5)),
                        color: const Color(0xFF101B2D),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: m.categoryImage.isNotEmpty
                          ? CachedNetworkImage(imageUrl: m.categoryImage, fit: BoxFit.cover)
                          : Icon(Icons.sports_esports, color: AppTheme.primary),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        m.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white12,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        "#${m.id}",
                        style: const TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.calendar_today, size: 13, color: AppTheme.primary),
                    const SizedBox(width: 6),
                    Text(
                      m.matchDate,
                      style: TextStyle(
                        color: AppTheme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A0E14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _statTile(
                              Icons.emoji_events,
                              Colors.amber,
                              "PRIZE",
                              "${m.prizePool.toStringAsFixed(0)} TK",
                            ),
                          ),
                          _vDivider(),
                          Expanded(
                            child: _statTile(Icons.person, AppTheme.primary, "TYPE", m.matchType),
                          ),
                          _vDivider(),
                          Expanded(
                            child: _statTile(
                              Icons.monetization_on,
                              Colors.greenAccent,
                              "FEE",
                              "${m.entryFee.toStringAsFixed(0)} TK",
                            ),
                          ),
                        ],
                      ),
                      const Divider(color: Colors.white10, height: 1),
                      Row(
                        children: [
                          Expanded(
                            child: _statTile(
                              Icons.gps_fixed,
                              Colors.redAccent,
                              "KILL",
                              "${m.perKill.toStringAsFixed(0)} TK",
                            ),
                          ),
                          _vDivider(),
                          Expanded(
                            child: _statTile(Icons.map, Colors.cyanAccent, "MAP", m.mapName),
                          ),
                          _vDivider(),
                          Expanded(
                            child: _statTile(Icons.visibility, Colors.purpleAccent, "POV", m.pov),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                "Players Joined",
                                style: TextStyle(color: Colors.white54, fontSize: 12),
                              ),
                              Text(
                                "${m.joinedCount}/${m.totalSlots}",
                                style: TextStyle(
                                  color: AppTheme.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 6,
                              backgroundColor: Colors.white12,
                              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primary),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: m.isJoined ? Colors.green : AppTheme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                      onPressed: m.isJoined
                          ? () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => MatchDetailsScreen(matchId: m.id),
                                ),
                              ).then((_) => _load());
                            }
                          : () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => MatchJoinFlowScreen(matchId: m.id),
                                ),
                              );
                              _load();
                            },
                      child: Text(
                        m.isJoined ? "JOINED" : "JOIN",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Colors.white10)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: _actionBtn(
                    Icons.group,
                    "SLOTS",
                    () => _openDetailsTab(m, tab: "slots"),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _actionBtn(
                    Icons.meeting_room,
                    "ROOM",
                    () => _openDetailsTab(m, tab: "room"),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _actionBtn(
                    Icons.emoji_events,
                    "PRIZES",
                    () => _showPrizes(m),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: const BoxDecoration(
              color: Color(0xFF0B8F5A),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(17)),
            ),
            child: Center(
              child: Text(
                "Starts in:  ${_countdown(m.matchDate)}",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openDetailsTab(MatchModel m, {required String tab}) {
    if (!m.isJoined) {
      _accessDenied(
        tab == "slots"
            ? "Join the match first to see players"
            : "You're not joined on this match",
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MatchDetailsScreen(matchId: m.id, initialTab: tab),
      ),
    ).then((_) => _load());
  }

  void _showPrizes(MatchModel m) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.emoji_events, color: AppTheme.primary, size: 28),
                const SizedBox(width: 8),
                const Text(
                  "Match Prizes",
                  style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: _prizeBox("1st Position", m.prize1, Colors.lightBlueAccent)),
                const SizedBox(width: 10),
                Expanded(child: _prizeBox("2nd Position", m.prize2, Colors.grey)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _prizeBox("3rd Position", m.prize3, Colors.orangeAccent)),
                const SizedBox(width: 10),
                Expanded(child: _prizeBox("4th Position", m.prize4, Colors.lightBlueAccent)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _prizeBox("5th Position", m.prize5, Colors.greenAccent)),
                const SizedBox(width: 10),
                Expanded(child: _prizeBox("Per Kill", m.perKill, Colors.redAccent)),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFB71C1C),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.emoji_events, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
                        "Total Prize",
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  Text(
                    "${m.prizePool.toStringAsFixed(0)} TK",
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _accessDenied(String msg) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF2A1414),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Icon(Icons.lock, color: Colors.redAccent, size: 40),
                  const SizedBox(height: 12),
                  const Text(
                    "Access Denied",
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    msg,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _prizeBox(String label, double amount, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1F29),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          Text(
            "${amount.toStringAsFixed(0)}",
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _statTile(IconData icon, Color color, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white54, fontSize: 10, letterSpacing: 0.5),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _vDivider() => Container(width: 1, height: 50, color: Colors.white10);

  Widget _actionBtn(IconData icon, String label, VoidCallback onTap) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppTheme.primary.withOpacity(0.15),
        foregroundColor: AppTheme.primary,
        side: BorderSide(color: AppTheme.primary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }
}
