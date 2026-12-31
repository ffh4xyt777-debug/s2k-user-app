import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../core/api_client.dart';
import '../core/user_message.dart';
import 'transaction_history_screen.dart';
import 'add_money_screen.dart';
import 'withdraw_screen.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  String available = "0";
  String deposited = "0";
  String winning = "0";
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _restoreWalletCache();
    _loadWallet();
  }

  Future<void> _restoreWalletCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString('cache_wallet');
      if (jsonStr != null) {
        final d = jsonDecode(jsonStr);
        if (mounted) setState(() {
          available = _fmt(d['available_balance']);
          deposited = _fmt(d['deposited_balance']);
          winning = _fmt(d['winning_balance']);
          loading = false;
        });
      }
    } catch (_) {}
  }

  Future<void> _saveWalletCache(Map<String, dynamic> res) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cache_wallet', jsonEncode({
        'available_balance': res['available_balance'],
        'deposited_balance': res['deposited_balance'],
        'winning_balance': res['winning_balance'],
      }));
    } catch (_) {}
  }

  Future<void> _loadWallet() async {
    try {
      final res = await ApiClient.get("wallet_info.php");
      if (res['status'] == 'success') {
        _saveWalletCache(res);
        setState(() {
          available = _fmt((double.tryParse("${res['available_balance'] ?? 0}") ?? 0) + (double.tryParse("${res['winning_balance'] ?? 0}") ?? 0));
          deposited = _fmt(res['deposited_balance']);
          winning = _fmt(res['winning_balance']);
        });
      }
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  Future<void> _openUrl(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) {
      UserMessage.show(context, "Link not set by admin", type: 'info');
      return;
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null) {
      UserMessage.show(context, "Invalid link", type: 'error');
      return;
    }
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) await launchUrl(uri, mode: LaunchMode.platformDefault);
    } catch (_) {
      UserMessage.show(context, "Cannot open link", type: 'error');
    }
  }

  String _fmt(dynamic raw) {
    final v = double.tryParse(raw.toString()) ?? 0;
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppTheme.primary,
          backgroundColor: AppTheme.card,
          onRefresh: () async {
            await _loadWallet();
            await Future.delayed(const Duration(milliseconds: 300));
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              // Header: Back + Bangla
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.arrow_back, color: Colors.white, size: 26),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E0E0E),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.primary.withOpacity(0.4)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.language, size: 16, color: AppTheme.primary),
                        const SizedBox(width: 6),
                        const Text("বাংলা", style: TextStyle(fontSize: 13, color: Colors.white70)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // মেইন ব্লু কার্ড
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0A1F8F), Color(0xFF1E40AF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1E40AF).withOpacity(0.4),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.account_balance_wallet, color: Colors.amber, size: 20),
                            const SizedBox(width: 8),
                            const Text("S2K TOUR",
                                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 15)),
                          ],
                        ),
                        const Text("WALLET",
                            style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, letterSpacing: 1)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text("Available Balance",
                        style: TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 6),
                    Text("৳ $available",
                        style: const TextStyle(
                            fontSize: 36, fontWeight: FontWeight.bold, color: Colors.white)),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Deposited + Winning
              Row(
                children: [
                  Expanded(child: _miniStat("DEPOSITED", "৳ $deposited", Icons.credit_card)),
                  const SizedBox(width: 12),
                  Expanded(child: _miniStat("WINNING", "৳ $winning", Icons.emoji_events)),
                ],
              ),
              const SizedBox(height: 16),

              // Add Money + Withdraw
              Row(
                children: [
                  Expanded(
                    child: _actionButton(
                      "Add Money",
                      Icons.add,
                      const Color(0xFF2563EB),
                      () {
                        Navigator.push(
                          context,
                          PageRouteBuilder(
                            transitionDuration: const Duration(milliseconds: 280),
                            pageBuilder: (_, __, ___) => const AddMoneyScreen(),
                            transitionsBuilder: (_, animation, __, child) {
                              final slide = Tween<Offset>(
                                begin: const Offset(1, 0),
                                end: Offset.zero,
                              ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
                              return SlideTransition(position: slide, child: child);
                            },
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _actionButton(
                      "Withdraw",
                      Icons.arrow_upward,
                      const Color(0xFF16A34A),
                      () {
                        Navigator.push(
                          context,
                          PageRouteBuilder(
                            transitionDuration: const Duration(milliseconds: 280),
                            pageBuilder: (_, __, ___) => const WithdrawScreen(),
                            transitionsBuilder: (_, animation, __, child) {
                              final slide = Tween<Offset>(
                                begin: const Offset(1, 0),
                                end: Offset.zero,
                              ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
                              return SlideTransition(position: slide, child: child);
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Transaction History + How to...
              _menuCard(Icons.receipt_long, "Transaction History", "View all your transactions", () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const TransactionHistoryScreen()));
              }),
              _menuCard(Icons.help_outline, "How to add money?", "Learn how to deposit money to your wallet", () => _openUrl(AppTheme.howAddMoneyLink)),
              _menuCard(Icons.sports_esports, "How to join a match?", "Learn how to join ongoing matches", () => _openUrl(AppTheme.howJoinMatchLink)),
              _menuCard(Icons.logout, "How to withdraw?", "Learn how to withdraw your winnings", () => _openUrl(AppTheme.howWithdrawLink)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniStat(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.amber, size: 26),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.white54, letterSpacing: 0.8)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
        ],
      ),
    );
  }

  Widget _actionButton(String label, IconData icon, Color color, VoidCallback onTap) {
    return _AnimatedButton(
      color: color,
      icon: icon,
      label: label,
      onTap: onTap,
    );
  }

  Widget _menuCard(IconData icon, String title, String subtitle, VoidCallback onTap) {
    return _AnimatedMenuCard(icon: icon, title: title, subtitle: subtitle, onTap: onTap);
  }
}

class _AnimatedButton extends StatefulWidget {
  final Color color;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _AnimatedButton({
    required this.color,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  State<_AnimatedButton> createState() => _AnimatedButtonState();
}

class _AnimatedButtonState extends State<_AnimatedButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _bounce;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _bounce = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
    );
  }

  void _onTap() {
    _ctrl.forward(from: 0).then((_) {
      _ctrl.reverse();
    });
    widget.onTap();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: AnimatedBuilder(
        animation: _bounce,
        builder: (_, child) {
          final scale = 1.0 - (_bounce.value * 0.12);
          final translateY = _bounce.value * 6;
          return Transform.translate(
            offset: Offset(0, translateY),
            child: Transform.scale(
              scale: scale,
              child: child,
            ),
          );
        },
        child: Container(
          height: 110,
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: widget.color.withOpacity(0.4),
                blurRadius: 14,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.icon, color: Colors.white, size: 32),
              const SizedBox(height: 6),
              Text(widget.label,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedMenuCard extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _AnimatedMenuCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  State<_AnimatedMenuCard> createState() => _AnimatedMenuCardState();
}

class _AnimatedMenuCardState extends State<_AnimatedMenuCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _bounce;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _bounce = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
    );
  }

  void _onTap() {
    _ctrl.forward(from: 0).then((_) {
      _ctrl.reverse();
    });
    widget.onTap();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: AnimatedBuilder(
        animation: _bounce,
        builder: (_, child) {
          final scale = 1.0 - (_bounce.value * 0.06);
          final translateY = _bounce.value * 4;
          return Transform.translate(
            offset: Offset(0, translateY),
            child: Transform.scale(
              scale: scale,
              child: child,
            ),
          );
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white10),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.primary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(widget.icon, color: AppTheme.primary, size: 22),
            ),
            title: Text(widget.title,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15)),
            subtitle: Text(widget.subtitle,
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
            trailing: const Icon(Icons.chevron_right, color: Colors.white54),
            onTap: widget.onTap,
          ),
        ),
      ),
    );
  }
}
