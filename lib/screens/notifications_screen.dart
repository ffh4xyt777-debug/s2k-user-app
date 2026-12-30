import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/api_client.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<dynamic> notifications = [];
  bool loading = true;
  int _tab = 0;
  final List<String> _tabs = ['All', 'App', 'Matches', 'Yours'];

  @override
  void initState() {
    super.initState();
    _markAsRead();
    _load();
  }

  Future<void> _markAsRead() async {
    try {
      await ApiClient.post("notifications.php", {"action": "mark_read"});
    } catch (_) {}
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final res = await ApiClient.get("notifications.php");
      if (res['status'] == 'success') {
        notifications = res['data'] ?? [];
      }
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  List<dynamic> get _filtered {
    if (_tab == 0) return notifications;
    final tag = _tabs[_tab].toLowerCase();
    return notifications.where((n) {
      final t = (n['title'] ?? '').toString().toLowerCase();
      final m = (n['message'] ?? '').toString().toLowerCase();
      if (tag == 'app') return t.contains('app') || t.contains('notice');
      if (tag == 'matches') return t.contains('match') || m.contains('slot') || m.contains('match') || m.contains('br ');
      if (tag == 'yours') return (n['user_id'] ?? 0).toString() == ApiClient.userId.toString();
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text("NOTIFICATIONS",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(40),
          child: Row(
            children: List.generate(_tabs.length, (i) {
              final selected = _tab == i;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _tab = i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: selected ? AppTheme.primary : Colors.transparent,
                          width: 3,
                        ),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        _tabs[i],
                        style: TextStyle(
                          color: selected ? AppTheme.primary : Colors.white54,
                          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : _filtered.isEmpty
              ? const Center(child: Text("No notifications", style: TextStyle(color: Colors.white54)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _filtered.length,
                  itemBuilder: (_, i) {
                    final n = _filtered[i];
                    return _notificationCard(n);
                  },
                ),
    );
  }

  Widget _notificationCard(Map<String, dynamic> n) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.primary.withOpacity(0.35), width: 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: Colors.amber.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.campaign, color: Colors.amber, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        n['title'] ?? '@ALL',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    Container(
                      width: 10, height: 10,
                      decoration: BoxDecoration(
                        color: Colors.greenAccent.withOpacity(0.8),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: Colors.greenAccent, blurRadius: 6, spreadRadius: 1),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  n['message'] ?? '',
                  style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 8),
                Text(
                  _formatDate(n['created_at'] ?? ''),
                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String raw) {
    if (raw.isEmpty) return '';
    try {
      final dt = DateTime.parse(raw);
      const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final m = dt.minute.toString().padLeft(2, '0');
      final ap = dt.hour >= 12 ? 'PM' : 'AM';
      return "${dt.day} ${months[dt.month - 1]} ${dt.year}, ${h.toString().padLeft(2, '0')}:$m $ap";
    } catch (_) {
      return raw;
    }
  }
}
