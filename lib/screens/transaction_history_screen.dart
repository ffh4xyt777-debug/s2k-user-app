import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/api_client.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() => _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<String> _tabs = ['Add Money', 'Entry', 'Reward', 'Withdraw'];
  final List<String> _tabKeys = ['deposit', 'entry', 'reward', 'withdraw'];

  final Map<String, List<dynamic>> _data = {
    'deposit': [],
    'entry': [],
    'reward': [],
    'withdraw': [],
  };
  final Map<String, bool> _loaded = {
    'deposit': false,
    'entry': false,
    'reward': false,
    'withdraw': false,
  };
  final Map<String, bool> _loading = {
    'deposit': false,
    'entry': false,
    'reward': false,
    'withdraw': false,
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _loadTab(_tabKeys[_tabController.index]);
      }
    });
    _loadTab('deposit');
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadTab(String key) async {
    if (_loading[key] == true) return;
    setState(() => _loading[key] = true);
    try {
      final res = await ApiClient.get(
          "transactions.php?user_id=${ApiClient.userId}&tab=$key");
      if (res['status'] == 'success') {
        _data[key] = res['data'] ?? [];
        _loaded[key] = true;
      }
    } catch (_) {}
    if (mounted) setState(() => _loading[key] = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text("Transaction History",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: AppTheme.primary,
          labelColor: AppTheme.primary,
          unselectedLabelColor: Colors.white54,
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: _tabKeys.map((key) => _tabView(key)).toList(),
      ),
    );
  }

  Widget _tabView(String key) {
    if (_loading[key] == true && !_loaded[key]!) {
      return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
    }

    final list = _data[key] ?? [];
    if (list.isEmpty) {
      return _EmptyHistoryView();
    }

    return RefreshIndicator(
      color: AppTheme.primary,
      backgroundColor: AppTheme.card,
      onRefresh: () async {
        _loaded[key] = false;
        await _loadTab(key);
      },
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        itemBuilder: (_, i) => _buildCard(key, list[i], i + 1),
      ),
    );
  }

  Widget _buildCard(String key, Map<String, dynamic> t, int index) {
    final amount = double.tryParse(t['amount'].toString()) ?? 0;
    final isEntry = key == 'entry';
    final isReward = key == 'reward';
    final isWithdraw = key == 'withdraw';

    Color amountColor = Colors.blueAccent;
    String prefix = "";
    String statusText = (t['status_text'] ?? t['status'] ?? '').toString().toUpperCase();
    Color statusColor = Colors.greenAccent;

    if (isReward) {
      final lost = statusText.contains('LOST');
      amountColor = lost ? Colors.redAccent : Colors.greenAccent;
      prefix = lost ? "- ৳" : "+ ৳";
      statusColor = lost ? Colors.redAccent : Colors.greenAccent;
    } else if (isEntry) {
      amountColor = Colors.blueAccent;
      prefix = "- ৳";
      statusColor = Colors.greenAccent;
      if (statusText.isEmpty) statusText = 'JOINED';
    } else if (isWithdraw) {
      amountColor = Colors.blueAccent;
      prefix = "- ৳";
      statusColor = Colors.greenAccent;
    } else {
      // deposit
      amountColor = Colors.blueAccent;
      prefix = "+ ৳";
      statusColor = Colors.greenAccent;
    }

    String title = "";
    if (isEntry) {
      title = "Entry (${t['match_type'] ?? 'MATCH'})";
    } else if (isReward) {
      title = statusText.contains('LOST') ? "Loss (${t['match_type'] ?? 'MATCH'})" : "Winnings (${t['match_type'] ?? 'MATCH'})";
    } else if (isWithdraw) {
      title = "Withdraw";
    } else {
      title = "Deposit";
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: amountColor.withOpacity(0.4),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30, height: 30,
                decoration: BoxDecoration(
                  color: amountColor.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text("#$index",
                      style: TextStyle(color: amountColor, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(_formatDate(t['created_at'] ?? ''),
                        style: const TextStyle(color: Colors.white54, fontSize: 11)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text("$prefix${amount.toStringAsFixed(0)}",
                      style: TextStyle(color: amountColor, fontWeight: FontWeight.bold, fontSize: 18)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(statusText.isNotEmpty ? statusText : "USED",
                        style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: Colors.white12),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: _infoCol("Payment Method", (t['method'] ?? 'N/A').toString().toUpperCase()),
              ),
              Expanded(
                child: _infoCol("TX ID", (t['trx_id'] ?? t['tx_id'] ?? 'N/A').toString()),
              ),
            ],
          ),
          if (isEntry || isReward) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: _infoCol("Match ID", (t['match_id'] ?? 'N/A').toString())),
                Expanded(child: _infoCol("TX ID", (t['trx_id'] ?? 'N/A').toString())),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text("Status", style: TextStyle(color: Colors.white54, fontSize: 10)),
                      Text(statusText, style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ),
          ],
          if ((t['players'] ?? '').toString().isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text("Players:", style: TextStyle(color: Colors.white54, fontSize: 10)),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              children: (t['players'] ?? '').toString().split(',').map((p) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF101B3A),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(p.trim(), style: const TextStyle(color: Colors.white, fontSize: 11)),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoCol(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10)),
        const SizedBox(height: 2),
        Text(value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
      ],
    );
  }

  String _formatDate(String raw) {
    if (raw.isEmpty) return 'N/A';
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

// খালি হিস্ট্রি অ্যানিমেশন (৫ নম্বর স্ক্রিনশটের মতো)
class _EmptyHistoryView extends StatefulWidget {
  @override
  State<_EmptyHistoryView> createState() => _EmptyHistoryViewState();
}

class _EmptyHistoryViewState extends State<_EmptyHistoryView>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _float;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _float = Tween<double>(begin: -8, end: 8).animate(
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
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _float,
            builder: (_, child) => Transform.translate(
              offset: Offset(0, _float.value),
              child: child,
            ),
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                color: AppTheme.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white12),
              ),
              child: Icon(Icons.inbox_outlined, size: 70, color: Colors.white24),
            ),
          ),
          const SizedBox(height: 24),
          const Text("No History Found",
              style: TextStyle(color: Colors.white54, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text("Your transactions will appear here",
              style: TextStyle(color: Colors.white38, fontSize: 13)),
        ],
      ),
    );
  }
}
