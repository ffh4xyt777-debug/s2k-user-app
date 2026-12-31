import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  List<int> mySlots = [];
  List<int> bookedSlots = [];
  int groupSize = 1;
  String roomId = '';
  String roomPassword = '';
  String myIgn = '';
  String categoryRules = '';
  String rulesTitle = '';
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

        groupSize = _asInt(res['group_size'], fallback: 1);
        if (groupSize < 1) groupSize = 1;

        mySlots = (res['my_slots'] ?? []).map<int>((e) => _asInt(e)).toList();
        bookedSlots = (res['booked_slots'] ?? []).map<int>((e) => _asInt(e)).toList();

        final cat = res['category'] ?? {};
        categoryRules = (cat['rules'] ?? '').toString();
        rulesTitle = (cat['rules_title'] ?? '').toString();
      } else {
        error = (res['message'] ?? 'Failed to load').toString();
      }
    } catch (_) {
      error = 'Network error';
    }
    if (mounted) setState(() => loading = false);
  }

  int _asInt(dynamic v, {int fallback = 0}) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('$v') ?? double.tryParse('$v')?.toInt() ?? fallback;
  }

  Future<void> _openJoinFlow() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MatchJoinFlowScreen(
        matchId: widget.matchId,
        totalSlotsHint: match?.totalSlots,
        groupSizeHint: groupSize,
        entryFeeHint: match?.entryFee,
        matchTypeHint: match?.matchType,
      ),
      ),
    );
    if (result == true) _load();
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

    final bySlot = <int, Map<String, dynamic>>{};
    for (final p in participants) {
      final slot = _asInt(p['slot']);
      if (slot > 0) bySlot[slot] = Map<String, dynamic>.from(p);
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF08111C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        builder: (_, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 42,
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
                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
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
                          color: const Color(0xFF101B2D),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white12),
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
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _slotTile(int slot, String name, bool isMe, {bool compact = false}) {
    final hasPlayer = name.isNotEmpty;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: compact ? 8 : 10),
      decoration: BoxDecoration(
        color: isMe
            ? const Color(0xFF102A43)
            : hasPlayer
                ? const Color(0xFF141C26)
                : const Color(0xFF0B1622),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isMe
              ? const Color(0xFF2196F3)
              : hasPlayer
                  ? Colors.white24
                  : Colors.white10,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: compact ? 12 : 14,
            backgroundColor: isMe
                ? const Color(0xFF1565C0)
                : AppTheme.primary.withOpacity(0.18),
            child: Text(
              "$slot",
              style: TextStyle(
                color: isMe ? Colors.white : const Color(0xFF64B5F6),
                fontWeight: FontWeight.bold,
                fontSize: compact ? 10 : 12,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              hasPlayer ? name : "-------",
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: hasPlayer ? Colors.white : const Color(0xFF64B5F6),
                fontWeight: hasPlayer ? FontWeight.w700 : FontWeight.w500,
                fontSize: compact ? 11 : 13,
              ),
            ),
          ),
          if (isMe) ...[
            const Icon(Icons.check_circle, size: 16, color: Colors.lightBlueAccent),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFF2196F3),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(Icons.edit, size: 13, color: Colors.white),
            ),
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
      backgroundColor: const Color(0xFF0A121C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: hasRoom ? const Color(0xFFB71C1C) : const Color(0xFF1565C0),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(hasRoom ? Icons.key : Icons.meeting_room, color: Colors.white),
                ),
                const SizedBox(width: 12),
                const Text(
                  "Room Details",
                  style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (hasRoom) ...[
              _roomCopyTile("Room ID", roomId),
              const SizedBox(height: 12),
              _roomCopyTile("Room Password", roomPassword),
            ] else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E1A2B),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF2196F3).withOpacity(0.45)),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.schedule, color: Color(0xFF42A5F5), size: 36),
                    SizedBox(height: 10),
                    Text(
                      "Room Details Coming Soon",
                      style: TextStyle(color: Color(0xFF42A5F5), fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 8),
                    Text(
                      "Room ID/Password will be provided 5 minutes before match starts. No notification will be sent, you need to get ID/Password from the app.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.5),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),
          ],
        ),
      ),
    );
  }

  Widget _roomCopyTile(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF141C26),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                const SizedBox(height: 3),
                Text(
                  value.isEmpty ? "Not published yet" : value,
                  style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: value.isEmpty
                ? null
                : () {
                    Clipboard.setData(ClipboardData(text: value));
                    UserMessage.show(context, "$label copied", type: 'success');
                  },
            icon: const Icon(Icons.copy, size: 15),
            label: const Text("Copy", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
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
      backgroundColor: const Color(0xFF0A121C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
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

  void _accessDenied(String msg) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0A121C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFF1565C0), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.meeting_room, color: Colors.white),
                ),
                const SizedBox(width: 12),
                const Text("Room Details", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF2A1414),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
              ),
              child: Column(
                children: [
                  const Icon(Icons.lock, color: Colors.redAccent, size: 38),
                  const SizedBox(height: 10),
                  const Text("Access Denied", style: TextStyle(color: Colors.redAccent, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF141414),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white24),
              ),
              child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
            ),
          ),
        ),
        title: Text(
          match?.categoryTitle ?? "Match Details",
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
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
                          child: Icon(Icons.sports_esports, color: AppTheme.primary),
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
                          m.matchDate,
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
                                Expanded(child: _statTile(Icons.monetization_on, Colors.greenAccent, "FEE", "${m.entryFee.toStringAsFixed(0)} TK")),
                              ],
                            ),
                          ),
                          const Divider(color: Colors.white10, height: 1),
                          IntrinsicHeight(
                            child: Row(
                              children: [
                                Expanded(child: _statTile(Icons.gps_fixed, Colors.redAccent, "KILL", "${m.perKill.toStringAsFixed(0)} TK")),
                                _vDivider(),
                                Expanded(child: _statTile(Icons.map, Colors.cyanAccent, "MAP", m.mapName)),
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
                              backgroundColor: isJoined ? Colors.green : AppTheme.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: isJoined ? null : _openJoinFlow,
                            child: Text(
                              isJoined ? "JOINED" : "JOIN",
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
                    Expanded(child: _actionBtn(Icons.group, "SLOTS", _openSlots)),
                    const SizedBox(width: 8),
                    Expanded(child: _actionBtn(Icons.meeting_room, "ROOM", _openRoom)),
                    const SizedBox(width: 8),
                    Expanded(child: _actionBtn(Icons.emoji_events, "PRIZES", _openPrizes)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF1D1408),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.amber.withOpacity(0.5)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 26),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  "You will get the custom ID password 2 to 4 minutes before the match starts in the Room Details Button.",
                  style: TextStyle(color: Colors.amber, fontSize: 13, height: 1.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Center(
          child: Text(
            "Match Instructions and Rules",
            style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF0D1117),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.primary.withOpacity(0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "${rulesTitle.isEmpty ? '"${m.categoryTitle}" ${m.matchType}' : rulesTitle} Match Rules & Conditions",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                categoryRules.isEmpty
                    ? "1. No cheating or hacking.\n2. Join room on time.\n3. Follow admin instructions."
                    : categoryRules,
                style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.6),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _statTile(IconData icon, Color color, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11, letterSpacing: 0.5)),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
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
}
