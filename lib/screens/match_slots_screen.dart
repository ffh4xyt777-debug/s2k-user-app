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

                // ---- slot grid (Solo / Duo / Squad) ----
                Expanded(
                  child: groupSize == 1 ? _soloGrid(bySlot) : _groupGrid(bySlot),
                ),
                /* old grid removed */
                if (false) Expanded(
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
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0E131B),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isMe
                                  ? AppTheme.primary
                                  : hasPlayer
                                      ? AppTheme.primary.withOpacity(0.55)
                                      : const Color(0xFF1E3A5F),
                              width: isMe ? 1.6 : 1.2,
                            ),
                            boxShadow: isMe
                                ? [
                                    BoxShadow(
                                      color: AppTheme.primary.withOpacity(0.25),
                                      blurRadius: 8,
                                      spreadRadius: 1,
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 26,
                                height: 26,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isMe
                                      ? AppTheme.primary
                                      : hasPlayer
                                          ? const Color(0xFF1E3A5F)
                                          : const Color(0xFF152233),
                                ),
                                child: Text(
                                  "$s",
                                  style: TextStyle(
                                    color: isMe ? Colors.white : const Color(0xFF7FB3D5),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  name,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: hasPlayer ? Colors.white : const Color(0xFF4A6572),
                                    fontWeight: hasPlayer ? FontWeight.bold : FontWeight.normal,
                                    fontStyle: hasPlayer ? FontStyle.normal : FontStyle.italic,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              if (isMe) ...[
                                const Icon(Icons.check_circle, color: Color(0xFF2196F3), size: 16),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primary,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(Icons.edit, color: Colors.white, size: 12),
                                ),
                              ],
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
    final ctrl = TextEditingController(text: currentName == '-------' ? '' : currentName);
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xFF0E131B),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppTheme.primary.withOpacity(0.6), width: 1.4),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withOpacity(0.25),
                blurRadius: 24,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.primary.withOpacity(0.5)),
                    ),
                    child: Icon(Icons.edit, color: AppTheme.primary, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Edit Player Name",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Slot $slot",
                          style: TextStyle(
                            color: AppTheme.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                controller: ctrl,
                maxLength: 20,
                autofocus: true,
                style: const TextStyle(color: Colors.white, fontSize: 15),
                decoration: InputDecoration(
                  hintText: "Enter player name",
                  hintStyle: const TextStyle(color: Colors.white38),
                  counterStyle: const TextStyle(color: Colors.white38),
                  filled: true,
                  fillColor: const Color(0xFF141C26),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Colors.white12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppTheme.primary, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: const BorderSide(color: Colors.white24),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text("Cancel", style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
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
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _soloGrid(Map<int, Map<String, dynamic>> bySlot) {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 3.6,
      ),
      itemCount: totalSlots,
      itemBuilder: (_, i) => _slotCell(i + 1, bySlot),
    );
  }

  Widget _groupGrid(Map<int, Map<String, dynamic>> bySlot) {
    final groups = <int, List<int>>{};
    for (int s = 1; s <= totalSlots; s++) {
      final g = (s - 1) ~/ groupSize;
      groups.putIfAbsent(g, () => []).add(s);
    }

    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: groupSize == 2 ? 2.25 : 1.55,
      ),
      itemCount: groups.length,
      itemBuilder: (_, idx) {
        final e = groups.entries.elementAt(idx);
        final gIdx = e.key;
        final slots = e.value;

        return Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF0E131B),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            children: [
              Text(
                "Group ${gIdx + 1}",
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Expanded(
                child: groupSize == 2
                    ? Row(
                        children: slots.map((s) => Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: _slotCell(s, bySlot),
                          ),
                        )).toList(),
                      )
                    : Column(
                        children: [
                          Expanded(
                            child: Row(
                              children: slots.take(2).map((s) => Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  child: _slotCell(s, bySlot),
                                ),
                              )).toList(),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Expanded(
                            child: Row(
                              children: slots.skip(2).take(2).map((s) => Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  child: _slotCell(s, bySlot),
                                ),
                              )).toList(),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _slotCell(int s, Map<int, Map<String, dynamic>> bySlot) {
    final p = bySlot[s];
    final hasPlayer = p != null && "${p['ff_ign'] ?? ''}".trim().isNotEmpty;
    final name = hasPlayer ? "${p['ff_ign']}" : '-------';
    final isMe = mySlots.contains(s);

    final borderColor = isMe
        ? AppTheme.primary
        : hasPlayer
            ? Colors.white24
            : Colors.white12;

    final badgeColor = isMe
        ? AppTheme.primary
        : hasPlayer
            ? Colors.white24
            : Colors.white10;

    return GestureDetector(
      onTap: isMe ? () => _editName(s, name) : null,
      child: CustomPaint(
        painter: _DashedBorderPainter(
          color: isMe ? AppTheme.primary : Colors.transparent,
          strokeWidth: isMe ? 1.5 : 0,
          radius: 10,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF0A1220),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isMe ? Colors.transparent : borderColor,
              width: 1,
            ),
            boxShadow: isMe
                ? [
                    BoxShadow(
                      color: AppTheme.primary.withOpacity(0.28),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: badgeColor,
                ),
                child: Text(
                  "$s",
                  style: TextStyle(
                    color: isMe
                        ? Colors.white
                        : hasPlayer
                            ? Colors.white70
                            : Colors.white38,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isMe
                        ? Colors.white
                        : hasPlayer
                            ? Colors.white
                            : Colors.white38,
                    fontWeight: isMe ? FontWeight.bold : FontWeight.w500,
                    fontSize: 11,
                  ),
                ),
              ),
              if (isMe) ...[
                const SizedBox(width: 3),
                const Icon(
                  Icons.check_circle,
                  color: AppTheme.primary,
                  size: 14,
                ),
                const SizedBox(width: 3),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.edit,
                    color: Colors.white,
                    size: 10,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }


}
class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double radius;
  _DashedBorderPainter({required this.color, required this.strokeWidth, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    if (strokeWidth <= 0) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    // dashed effect
    final dashWidth = 4.0;
    final dashSpace = 3.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(
          metric.extractPath(distance, distance + dashWidth),
          paint,
        );
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

