import 'dart:async';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../core/user_message.dart';
import '../models/match_model.dart';
import 'match_join_flow_screen.dart';
import 'match_details_screen.dart';
import 'match_slots_screen.dart';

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

  String _formatDate(String dateStr) {
    try {
      final dt = DateTime.parse(dateStr.replaceAll(' ', 'T'));
      const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      final h24 = dt.hour;
      final ampm = h24 >= 12 ? 'PM' : 'AM';
      final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
      final mm = dt.minute.toString().padLeft(2, '0');
      return "${dt.day.toString().padLeft(2, '0')}, ${months[dt.month - 1]}, ${dt.year} - ${h12.toString().padLeft(2, '0')}:$mm $ampm";
    } catch (_) {
      return dateStr;
    }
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
        title: Text(widget.categoryTitle, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => MatchDetailsScreen(matchId: m.id)),
        ).then((_) => _load());
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 18),
        decoration: BoxDecoration(
          color: const Color(0xFF0D1117),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.primary.withOpacity(0.75), width: 1.3),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withOpacity(0.15),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E2633),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          "#${m.id}",
                          style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.primary.withOpacity(0.8), width: 1.5),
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
                            fontSize: 15,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.calendar_month, size: 16, color: AppTheme.primary),
                      const SizedBox(width: 6),
                      Text(
                        _formatDate(m.matchDate),
                        style: TextStyle(color: AppTheme.primary, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF080B10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Column(
                      children: [
                        IntrinsicHeight(
                          child: Row(
                            children: [
                              Expanded(child: _statTile(Icons.emoji_events, Colors.amber, "PRIZE", "${m.prizePool.toStringAsFixed(0)} TK")),
                              _vDivider(),
                              Expanded(child: _statTile(Icons.person, AppTheme.primary, "TYPE", m.matchType)),
                              _vDivider(),
                              Expanded(child: _statTile(FontAwesomeIcons.coins, Colors.greenAccent, "FEE", "${m.entryFee.toStringAsFixed(0)} TK")),
                            ],
                          ),
                        ),
                        const Divider(color: Colors.white10, height: 1),
                        IntrinsicHeight(
                          child: Row(
                            children: [
                              Expanded(child: _statTile(FontAwesomeIcons.skullCrossbones, Colors.redAccent, "KILL", "${m.perKill.toStringAsFixed(0)} TK")),
                              _vDivider(),
                              Expanded(child: _statTile(FontAwesomeIcons.mapLocationDot, Colors.cyanAccent, "MAP", m.mapName)),
                              _vDivider(),
                              Expanded(child: _statTile(Icons.remove_red_eye_outlined, Colors.purpleAccent, "POV", m.pov)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("Players Joined", style: TextStyle(color: Colors.white60, fontSize: 13)),
                                Text(
                                  "${m.joinedCount}/${m.totalSlots}",
                                  style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 7,
                                backgroundColor: Colors.white12,
                                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primary),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      SizedBox(
                        width: 100,
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: EdgeInsets.zero,
                          ),
                          onPressed: m.isJoined
                              ? () {
                                  UserMessage.show(context, "Already joined", type: 'error');
                                }
                              : () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => MatchJoinFlowScreen(
                                  matchId: m.id,
                                  totalSlotsHint: m.totalSlots,
                                  groupSizeHint: _groupSizeFor(m.matchType),
                                  entryFeeHint: m.entryFee,
                                  matchTypeHint: m.matchType,
                                ),
                                    ),
                                  );
                                  _load();
                                },
                          child: Text(
                            m.isJoined ? "JOINED" : "JOIN",
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 4, 10, 12),
              child: Row(
                children: [
                  Expanded(child: _actionBtn(Icons.group, "SLOTS", () => _openDetailsTab(m, tab: "slots"))),
                  const SizedBox(width: 8),
                  Expanded(child: _actionBtn(Icons.meeting_room, "ROOM", () => _showRoomSheet(m))),
                  const SizedBox(width: 8),
                  Expanded(child: _actionBtn(Icons.emoji_events, "PRIZES", () => _showPrizes(m))),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              color: const Color(0xFF0B8F5A),
              child: Center(
                child: Text(
                  "Starts in:  ${_countdown(m.matchDate)}",
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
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
    if (tab == "slots") {
      // Open the slots/players list page directly (skip details page)
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MatchSlotsScreen(
            matchId: m.id,
            categoryTitle: m.categoryTitle,
            matchType: m.matchType,
            matchDate: m.matchDate,
            entryFee: m.entryFee,
            totalSlotsHint: m.totalSlots,
          ),
        ),
      ).then((_) => _load());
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
      backgroundColor: const Color(0xFF0A121C),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppTheme.primary, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.emoji_events, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                const Text("Match Prizes", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(child: _prizeBox("1st Winner", m.prize1, Colors.amber)),
              const SizedBox(width: 10),
              Expanded(child: _prizeBox("2nd Position", m.prize2, Colors.grey)),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _prizeBox("3rd Position", m.prize3, Colors.brown)),
              const SizedBox(width: 10),
              Expanded(child: _prizeBox("4th Position", m.prize4, Colors.lightBlueAccent)),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _prizeBox("5th Position", m.prize5, Colors.greenAccent)),
              const SizedBox(width: 10),
              Expanded(child: _prizeBox("Per Kill", m.perKill, Colors.redAccent)),
            ]),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(color: AppTheme.primary, borderRadius: BorderRadius.circular(14)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(children: [
                    Icon(Icons.emoji_events, color: Colors.white),
                    SizedBox(width: 8),
                    Text("Total Prize", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ]),
                  Text(
                    "${m.prizePool.toStringAsFixed(0)} TK",
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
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
      backgroundColor: const Color(0xFF0A121C),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.meeting_room, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                const Text("Room Details", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
              decoration: BoxDecoration(
                color: const Color(0xFF1A0E0E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
              ),
              child: Column(
                children: [
                  const Icon(Icons.lock, color: Colors.redAccent, size: 44),
                  const SizedBox(height: 12),
                  const Text("Access Denied", style: TextStyle(color: Colors.redAccent, fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 14)),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  void _showRoomSheet(MatchModel m) {
    if (!m.isJoined) {
      _accessDenied("You're not joined on this match");
      return;
    }
    final hasRoom = m.roomId.trim().isNotEmpty || m.roomPassword.trim().isNotEmpty;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0A121C),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: hasRoom ? AppTheme.primary : Colors.redAccent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.meeting_room, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                const Text("Room Details", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 16),
            if (!hasRoom)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
                decoration: BoxDecoration(
                  color: const Color(0xFF0D1B2A),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.lightBlueAccent.withOpacity(0.45)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.access_time, color: Colors.lightBlueAccent, size: 44),
                    const SizedBox(height: 12),
                    const Text("Room Details Coming Soon", style: TextStyle(color: Colors.lightBlueAccent, fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text(
                      "Room ID/Password will be provided 5 minutes before match starts. No notification will be sent, you need to get ID/Password from the app.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
                    ),
                  ],
                ),
              )
            else ...[
              _roomCopyTile("Room ID", m.roomId),
              const SizedBox(height: 10),
              _roomCopyTile("Room Password", m.roomPassword),
            ],
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _roomCopyTile(String label, String value) {
    final v = value.trim();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF141C26),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primary.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                const SizedBox(height: 4),
                Text(
                  v.isEmpty ? "Not published yet" : v,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.copy, color: Colors.white70, size: 20),
            onPressed: v.isEmpty
                ? null
                : () async {
                    await Clipboard.setData(ClipboardData(text: v));
                    if (mounted) UserMessage.show(context, "$label copied", type: 'success');
                  },
          ),
        ],
      ),
    );
  }

  Widget _prizeBox(String label, double amount, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF141C26),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.45)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          Text("${amount.toStringAsFixed(0)}", style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 15)),
        ],
      ),
    );
  }

  Widget _statTile(IconData icon, Color color, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10, letterSpacing: 0.5)),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _vDivider() => Container(width: 1, color: Colors.white10);

  Widget _actionBtn(IconData icon, String label, VoidCallback onTap) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 17),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
    );
  }

  int _groupSizeFor(String type) {
    final t = type.toLowerCase();
    if (t.contains('duo')) return 2;
    if (t.contains('squad')) return 4;
    return 1;
  }
}
