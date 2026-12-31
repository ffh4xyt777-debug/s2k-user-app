import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../core/user_message.dart';
import '../models/match_model.dart';
import 'match_join_flow_screen.dart';

class MatchDetailsScreen extends StatefulWidget {
  final int matchId;
  final String? initialTab;
  const MatchDetailsScreen({super.key, required this.matchId, this.initialTab});

  @override
  State<MatchDetailsScreen> createState() => _MatchDetailsScreenState();
}

class _MatchDetailsScreenState extends State<MatchDetailsScreen> {
  MatchModel? match;
  bool loading = true;
  bool isJoined = false;
  List<dynamic> participants = [];
  String roomId = '';
  String roomPassword = '';
  String myIgn = '';
  List<int> mySlots = [];
  int groupSize = 1;
  List<int> bookedSlots = [];
  String error = '';

  @override
  void initState() {
    super.initState();
    _load().then((_) {
      if (!mounted) return;
      if (widget.initialTab == "slots") {
        _openSlots();
      } else if (widget.initialTab == "room") {
        _openRoom();
      }
    });
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final res = await ApiClient.get("match_details.php?match_id=${widget.matchId}");
      if (res['status'] == 'success') {
        match = MatchModel.fromJson(res['match'] ?? {});
        isJoined = (res['is_joined'] == true || res['is_joined'] == 1 || res['is_joined'] == "1");
        participants = res['participants'] ?? [];
        roomId = (res['room_id'] ?? '').toString();
        roomPassword = (res['room_password'] ?? '').toString();
        myIgn = (res['my_ign'] ?? '').toString();
        groupSize = int.tryParse('${res['group_size']}') ?? 1;
        if (groupSize < 1) groupSize = 1;
        mySlots = (res['my_slots'] ?? []).map<int>((e) => int.tryParse('$e') ?? 0).toList();
        bookedSlots = (res['booked_slots'] ?? []).map<int>((e) => int.tryParse('$e') ?? 0).toList();
      } else {
        error = (res['message'] ?? 'Failed to load').toString();
      }
    } catch (_) {
      error = 'Network error';
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _openJoinFlow() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MatchJoinFlowScreen(matchId: widget.matchId),
      ),
    );
    if (result == true) {
      _load();
    }
  }

  void _openSlots() {
    if (!isJoined) {
      _accessDenied("Join the match first to see players");
      return;
    }

    final totalSlots = match?.totalSlots ?? 0;
    final groups = <int, List<int>>{};
    for (int s = 1; s <= totalSlots; s++) {
      final g = (s - 1) ~/ groupSize;
      groups.putIfAbsent(g, () => []).add(s);
    }

    final Map<int, Map<String, dynamic>> bySlot = {};
    for (final p in participants) {
      final slot = int.tryParse('${p['slot']}') ?? 0;
      if (slot > 0) {
        bySlot[slot] = Map<String, dynamic>.from(p);
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        maxChildSize: 0.95,
        builder: (_, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                "Match Slots",
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                children: [
                  if (groupSize == 1)
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 3.2,
                      ),
                      itemCount: totalSlots,
                      itemBuilder: (_, i) {
                        final s = i + 1;
                        final p = bySlot[s];
                        final name = (p?['ff_ign'] ?? '').toString();
                        final isMe = mySlots.contains(s);
                        return _slotTile(s, name, isMe);
                      },
                    )
                  else
                    ...groups.entries.map((e) {
                      final gIdx = e.key;
                      final slots = e.value;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF141414),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Column(
                          children: [
                            Text(
                              "Group ${gIdx + 1}",
                              style: const TextStyle(color: Colors.white38, fontSize: 11),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: slots.map((s) {
                                final p = bySlot[s];
                                final name = (p?['ff_ign'] ?? '').toString();
                                final isMe = mySlots.contains(s);
                                return Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 3),
                                    child: _slotTile(s, name, isMe, compact: true),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _slotTile(int slot, String name, bool isMe, {bool compact = false}) {
    final booked = name.isNotEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: compact ? 8 : 10),
      decoration: BoxDecoration(
        color: isMe
            ? const Color(0xFF102A43)
            : booked
                ? const Color(0xFF141C26)
                : const Color(0xFF0E0E0E),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isMe
              ? AppTheme.primary
              : booked
                  ? Colors.white24
                  : Colors.white10,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: compact ? 12 : 14,
            backgroundColor: AppTheme.primary.withOpacity(0.2),
            child: Text(
              "$slot",
              style: TextStyle(
                color: AppTheme.primary,
                fontWeight: FontWeight.bold,
                fontSize: compact ? 10 : 12,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              booked ? name : "-------",
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: booked ? Colors.white : Colors.white38,
                fontWeight: booked ? FontWeight.w600 : FontWeight.normal,
                fontSize: compact ? 11 : 13,
              ),
            ),
          ),
          if (isMe) ...[
            const Icon(Icons.check_circle, size: 15, color: Colors.lightBlueAccent),
            const SizedBox(width: 4),
            const Icon(Icons.edit, size: 14, color: Colors.lightBlueAccent),
          ],
        ],
      ),
    );
  }

  void _openRoom() {
    if (!isJoined) {
      _accessDenied("You're not joined on this match");
      return;
    }

    final hasRoom = roomId.isNotEmpty || roomPassword.isNotEmpty;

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
            Row(
              children: [
                Icon(Icons.meeting_room, color: AppTheme.primary),
                const SizedBox(width: 10),
                const Text(
                  "Room Details",
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (hasRoom) ...[
              _roomTile("Room ID", roomId.isEmpty ? "Not published yet" : roomId),
              const SizedBox(height: 12),
              _roomTile("Room Password", roomPassword.isEmpty ? "Not published yet" : roomPassword),
            ] else
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFF101B2D),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.lightBlueAccent.withOpacity(0.4)),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.schedule, color: Colors.lightBlueAccent, size: 36),
                    SizedBox(height: 10),
                    Text(
                      "Room Details Coming Soon",
                      style: TextStyle(
                        color: Colors.lightBlueAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      "Room ID/Password will be provided 5 minutes before match starts. No notification will be sent, you need to get ID/Password from the app.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.5),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _roomTile(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2230),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70)),
          Text(
            value,
            style: const TextStyle(
              color: Colors.amber,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  void _openPrizes() {
    if (match == null) return;
    final m = match!;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        title: const Text("Match Details", style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : error.isNotEmpty
              ? Center(child: Text(error, style: const TextStyle(color: Colors.redAccent)))
              : match == null
                  ? const Center(child: Text("No data", style: TextStyle(color: Colors.white54)))
                  : RefreshIndicator(
                      onRefresh: _load,
                      color: AppTheme.primary,
                      backgroundColor: AppTheme.card,
                      child: ListView(
                        padding: const EdgeInsets.all(14),
                        children: [_buildCard(match!)],
                      ),
                    ),
    );
  }

  Widget _buildCard(MatchModel m) {
    final progress = m.totalSlots > 0 ? (m.joinedCount / m.totalSlots).clamp(0.0, 1.0) : 0.0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.primary.withOpacity(0.35), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.primary.withOpacity(0.5)),
                  color: const Color(0xFF101B2D),
                ),
                child: Icon(Icons.sports_esports, color: AppTheme.primary),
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
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.calendar_today, size: 14, color: AppTheme.primary),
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
          const SizedBox(height: 14),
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
                  backgroundColor: isJoined ? Colors.green : AppTheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                onPressed: isJoined ? null : _openJoinFlow,
                child: Text(
                  isJoined ? "JOINED" : "JOIN",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _actionBtn(Icons.group, "SLOTS", _openSlots)),
              const SizedBox(width: 8),
              Expanded(child: _actionBtn(Icons.meeting_room, "ROOM", _openRoom)),
              const SizedBox(width: 8),
              Expanded(child: _actionBtn(Icons.emoji_events, "PRIZES", _openPrizes)),
            ],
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
