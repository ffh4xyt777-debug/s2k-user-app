import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../core/user_message.dart';
import '../models/match_model.dart';

class MatchDetailsScreen extends StatefulWidget {
  final int matchId;
  const MatchDetailsScreen({super.key, required this.matchId});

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
  String error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { loading = true; error = ''; });
    try {
      final res = await ApiClient.get("match_details.php?match_id=${widget.matchId}");
      if (res['status'] == 'success') {
        match = MatchModel.fromJson(res['match'] ?? {});
        isJoined = (res['is_joined'] == true || res['is_joined'] == 1 || res['is_joined'] == "1");
        participants = res['participants'] ?? [];
        roomId = res['room_id'] ?? '';
        roomPassword = res['room_password'] ?? '';
        myIgn = res['my_ign'] ?? '';
      } else {
        error = res['message'] ?? 'Failed to load';
      }
    } catch (_) {
      error = 'Network error';
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _join() async {
    final ignCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.card,
        title: const Text("Join Match", style: TextStyle(color: Colors.amber)),
        content: TextField(
          controller: ignCtrl,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: "Enter Free Fire IGN",
            labelStyle: const TextStyle(color: Colors.white54),
            enabledBorder: const OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
            focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppTheme.primary)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel", style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary, foregroundColor: Colors.white),
            onPressed: () async {
              if (ignCtrl.text.trim().isEmpty) return;
              Navigator.pop(context);
              final res = await ApiClient.post("match_join.php", {
                "match_id": widget.matchId,
                "ff_ign": ignCtrl.text.trim(),
              });
              if (mounted) {
                UserMessage.show(context, res['message'] ?? 'Done', type: res['status'] == 'success' ? 'success' : 'error');
              }
              if (res['status'] == 'success') _load();
            },
            child: const Text("Confirm Join", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _openSlots() {
    if (!isJoined) {
      _accessDenied("Join the match first to see players");
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.9,
        builder: (_, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4))),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text("Match Slots", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollCtrl,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: participants.length,
                itemBuilder: (_, i) {
                  final p = participants[i];
                  final isMe = p['ff_ign'] == myIgn;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF141C26),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isMe ? AppTheme.primary : Colors.white12, width: isMe ? 1.5 : 1),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: AppTheme.primary.withOpacity(0.2),
                          child: Text("${i + 1}", style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold, fontSize: 13)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text("${p['ff_ign'] ?? ''}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
                        if (isMe) Icon(Icons.check_circle, size: 16, color: AppTheme.primary),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openRoom() {
    if (!isJoined) {
      _accessDenied("You're not joined on this match");
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(Icons.meeting_room, color: AppTheme.primary),
                const SizedBox(width: 10),
                const Text("Room Details", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 20),
            _roomTile("Room ID", roomId.isEmpty ? "Not published yet" : roomId),
            const SizedBox(height: 12),
            _roomTile("Room Password", roomPassword.isEmpty ? "Not published yet" : roomPassword),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _roomTile(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(color: const Color(0xFF1B2230), borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70)),
          Text(value, style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 16)),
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
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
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
                const Text("Match Prizes", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: _prizeBox("1st Winner", m.prize1, Colors.amber)),
                const SizedBox(width: 10),
                Expanded(child: _prizeBox("2nd Position", m.prize2, Colors.grey)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _prizeBox("3rd Position", m.prize3, Colors.brown)),
                const SizedBox(width: 10),
                Expanded(child: _prizeBox("4th Position", m.prize4, AppTheme.primary)),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: const Color(0xFF1C1218), borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(children: [Icon(Icons.gps_fixed, color: Colors.redAccent, size: 18), SizedBox(width: 8), Text("Per Kill", style: TextStyle(color: Colors.white))]),
                  Text("${m.perKill.toStringAsFixed(0)}", style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(color: AppTheme.primary, borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(children: [Icon(Icons.emoji_events, color: Colors.white), SizedBox(width: 8), Text("Total Prize", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))]),
                  Text("${m.prizePool.toStringAsFixed(0)} TK", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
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
      decoration: BoxDecoration(color: const Color(0xFF1A1F29), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.4))),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          Text("${amount.toStringAsFixed(0)}", style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  void _accessDenied(String msg) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: const Color(0xFF2A1414), borderRadius: BorderRadius.circular(16)),
              child: Column(
                children: [
                  const Icon(Icons.lock, color: Colors.redAccent, size: 40),
                  const SizedBox(height: 12),
                  const Text("Access Denied", style: TextStyle(color: Colors.redAccent, fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 13)),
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
                width: 50, height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.primary.withOpacity(0.5)),
                  color: const Color(0xFF101B2D),
                ),
                child: Icon(Icons.sports_esports, color: AppTheme.primary),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(m.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(6)),
                child: Text("#${m.id}", style: const TextStyle(color: Colors.white70, fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.calendar_today, size: 14, color: AppTheme.primary),
              const SizedBox(width: 6),
              Text(m.matchDate, style: TextStyle(color: AppTheme.primary, fontSize: 12, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(color: const Color(0xFF0A0E14), borderRadius: BorderRadius.circular(14)),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _statTile(Icons.emoji_events, Colors.amber, "PRIZE", "${m.prizePool.toStringAsFixed(0)} TK")),
                    _vDivider(),
                    Expanded(child: _statTile(Icons.person, AppTheme.primary, "TYPE", m.matchType)),
                    _vDivider(),
                    Expanded(child: _statTile(Icons.monetization_on, Colors.greenAccent, "FEE", "${m.entryFee.toStringAsFixed(0)} TK")),
                  ],
                ),
                const Divider(color: Colors.white10, height: 1),
                Row(
                  children: [
                    Expanded(child: _statTile(Icons.gps_fixed, Colors.redAccent, "KILL", "${m.perKill.toStringAsFixed(0)} TK")),
                    _vDivider(),
                    Expanded(child: _statTile(Icons.map, Colors.cyanAccent, "MAP", m.mapName)),
                    _vDivider(),
                    Expanded(child: _statTile(Icons.visibility, Colors.purpleAccent, "POV", m.pov)),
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
                        const Text("Players Joined", style: TextStyle(color: Colors.white54, fontSize: 12)),
                        Text("${m.joinedCount}/${m.totalSlots}", style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold, fontSize: 12)),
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
                onPressed: isJoined ? null : _join,
                child: Text(isJoined ? "JOINED" : "JOIN", style: const TextStyle(fontWeight: FontWeight.bold)),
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
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10, letterSpacing: 0.5)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13), overflow: TextOverflow.ellipsis),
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
