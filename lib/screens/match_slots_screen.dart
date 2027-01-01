import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../core/user_message.dart';
import '../models/match_model.dart';

class MatchSlotsScreen extends StatefulWidget {
  final int matchId;
  final String? categoryTitle;
  final String? matchType;
  final String? matchDate;
  final double? entryFee;
  final int? totalSlotsHint;

  const MatchSlotsScreen({
    super.key,
    required this.matchId,
    this.categoryTitle,
    this.matchType,
    this.matchDate,
    this.entryFee,
    this.totalSlotsHint,
  });

  @override
  State<MatchSlotsScreen> createState() => _MatchSlotsScreenState();
}

class _MatchSlotsScreenState extends State<MatchSlotsScreen> {
  bool loading = true;
  bool isJoined = false;
  List<dynamic> participants = [];
  List<int> mySlots = [];
  int groupSize = 1;
  int totalSlots = 0;
  String matchType = 'Solo';
  String matchDate = '';
  double entryFee = 0;
  String categoryTitle = '';
  String myIgn = '';

  @override
  void initState() {
    super.initState();
    totalSlots = widget.totalSlotsHint ?? 0;
    if (widget.matchType != null) matchType = widget.matchType!;
    if (widget.matchDate != null) matchDate = widget.matchDate!;
    if (widget.entryFee != null) entryFee = widget.entryFee!;
    if (widget.categoryTitle != null) categoryTitle = widget.categoryTitle!;
    _load();
  }

  int _asInt(dynamic v, {int fallback = 0}) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('$v') ?? double.tryParse('$v')?.toInt() ?? fallback;
  }

  double _asDouble(dynamic v, {double fallback = 0}) {
    if (v is num) return v.toDouble();
    return double.tryParse('$v') ?? fallback;
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final res = await ApiClient.get("match_details.php?match_id=${widget.matchId}");
      if (res['status'] == 'success') {
        final m = Map<String, dynamic>.from(res['match'] ?? {});
        final c = Map<String, dynamic>.from(res['category'] ?? {});
        isJoined = (res['is_joined'] == true || res['is_joined'] == 1 || res['is_joined'] == "1");
        participants = res['participants'] ?? [];
        mySlots = (res['my_slots'] ?? []).map<int>((e) => _asInt(e)).toList();
        groupSize = _asInt(res['group_size'], fallback: 1);
        if (groupSize < 1) groupSize = 1;
        final ts = _asInt(m['total_slots']);
        if (ts > 0) totalSlots = ts;
        matchType = '${m['match_type'] ?? matchType}';
        matchDate = '${m['match_date'] ?? matchDate}';
        entryFee = _asDouble(m['entry_fee'], fallback: entryFee);
        categoryTitle = '${c['title'] ?? categoryTitle}';
        myIgn = '${res['my_ign'] ?? ''}';
      }
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  String _formatDate(String raw) {
    try {
      final dt = DateTime.parse(raw.replaceAll(' ', 'T'));
      const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return "${dt.day}, ${months[dt.month - 1]}, ${dt.year}";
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
    final bySlot = <int, Map<String, dynamic>>{};
    for (final p in participants) {
      final slot = _asInt(p['slot']);
      if (slot > 0) bySlot[slot] = Map<String, dynamic>.from(p);
    }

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
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "#${widget.matchId}",
              style: const TextStyle(
                color: Color(0xFFE91E63),
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.copy, color: Color(0xFFE91E63), size: 16),
          ],
        ),
        centerTitle: true,
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : Column(
              children: [
                // ---- Info box ----
                Container(
                  margin: const EdgeInsets.all(14),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A0E14),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _infoRow(
                              Icons.sports_esports,
                              const Color(0xFFE91E63),
                              "Match Type",
                              matchType,
                            ),
                          ),
                          Expanded(
                            child: _infoRow(
                              Icons.calendar_today,
                              const Color(0xFFE91E63),
                              "Date",
                              _formatDate(matchDate),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _infoRow(
                              Icons.access_time,
                              const Color(0xFFE91E63),
                              "Time",
                              _formatTime(matchDate),
                            ),
                          ),
                          Expanded(
                            child: _infoRow(
                              Icons.monetization_on,
                              const Color(0xFFE91E63),
                              "Entry Fee",
                              "${entryFee.toStringAsFixed(0)} TK",
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // ---- Slots List header ----
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Slots List",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        "${participants.length} Joined",
                        style: const TextStyle(color: Colors.white54, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // ---- 2-column slot grid ----
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 3.6,
                    ),
                    itemCount: totalSlots,
                    itemBuilder: (_, i) {
                      final s = i + 1;
                      final p = bySlot[s];
                      final hasPlayer = p != null && "${p['ff_ign'] ?? ''}".trim().isNotEmpty;
                      final name = hasPlayer ? "${p['ff_ign']}" : '-------';
                      final isMe = mySlots.contains(s);

                      return GestureDetector(
                        onTap: isMe ? () => _editName(s, name) : null,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0A0E14),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isMe
                                  ? AppTheme.primary
                                  : hasPlayer
                                      ? AppTheme.primary.withOpacity(0.6)
                                      : AppTheme.primary.withOpacity(0.3),
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(
                                "$s.",
                                style: TextStyle(
                                  color: isMe ? AppTheme.primary : Colors.white70,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  name,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: hasPlayer ? Colors.white : Colors.white38,
                                    fontWeight: hasPlayer ? FontWeight.bold : FontWeight.normal,
                                    fontStyle: hasPlayer ? FontStyle.normal : FontStyle.italic,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              if (isMe)
                                Icon(Icons.edit, color: AppTheme.primary, size: 16),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _infoRow(IconData icon, Color color, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _editName(int slot, String currentName) {
    final ctrl = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF141414),
        title: Text(
          "Edit Name (Slot $slot)",
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: ctrl,
          maxLength: 20,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: "Enter new name",
            hintStyle: const TextStyle(color: Colors.white38),
            counterStyle: const TextStyle(color: Colors.white38),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel", style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final v = ctrl.text.trim();
              if (v.length < 3) {
                UserMessage.show(context, "Name must be at least 3 characters", type: 'error');
                return;
              }
              Navigator.pop(context);
              UserMessage.show(context, "Name update coming soon", type: 'info');
            },
            child: const Text("Save", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
