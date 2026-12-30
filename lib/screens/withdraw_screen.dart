import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../core/api_client.dart';
import '../core/user_message.dart';

class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key});

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  String selectedMethod = "bKash";
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController amountController = TextEditingController();

  double winningBalance = 0;
  int limitUsed = 0;
  int limitTotal = 2;
  int limitTimeHours = 24;
  double minWithdraw = 50;
  double maxWithdraw = 0;
  bool loading = true;

  // Live countdown timer
  Timer? _countdownTimer;
  Duration _remainingTime = Duration.zero;

  @override
  void initState() {
    super.initState();
    _restoreWithdrawCache();
    _loadWithdrawInfo();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    phoneController.dispose();
    amountController.dispose();
    super.dispose();
  }

  Future<void> _restoreWithdrawCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString('cache_withdraw_info');
      if (jsonStr != null) {
        final d = jsonDecode(jsonStr);
        if (mounted) setState(() {
          winningBalance = double.tryParse("\${d['winning_balance'] ?? 0}") ?? 0;
          limitUsed = int.tryParse("\${d['daily_limit_used'] ?? 0}") ?? 0;
          limitTotal = int.tryParse("\${d['daily_limit_total'] ?? 2}") ?? 2;
          limitTimeHours = int.tryParse("\${d['limit_time'] ?? 24}") ?? 24;
          minWithdraw = double.tryParse("\${d['min_withdraw'] ?? 50}") ?? 50;
          maxWithdraw = double.tryParse("\${d['max_withdraw'] ?? 0}") ?? 0;
          loading = false;
        });
      }
    } catch (_) {}
  }

  Future<void> _saveWithdrawCache(Map<String, dynamic> res) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cache_withdraw_info', jsonEncode(res));
    } catch (_) {}
  }

  Future<void> _loadWithdrawInfo() async {
    try {
      final res = await ApiClient.get("withdraw_info.php");
      print("WITHDRAW_INFO RESPONSE: $res");
      if (res['status'] == 'success') {
        _saveWithdrawCache(res);
        setState(() {
          winningBalance = double.tryParse("${res['winning_balance'] ?? 0}") ?? 0;
          limitUsed = int.tryParse("${res['daily_limit_used'] ?? 0}") ?? 0;
          limitTotal = int.tryParse("${res['daily_limit_total'] ?? 2}") ?? 2;
          limitTimeHours = int.tryParse("${res['limit_time'] ?? 24}") ?? 24;
          minWithdraw = double.tryParse("${res['min_withdraw'] ?? 50}") ?? 50;
          maxWithdraw = double.tryParse("${res['max_withdraw'] ?? winningBalance}") ?? winningBalance;
        });

        // Start countdown if limit reached
        if (limitUsed >= limitTotal) {
          _startCountdown(limitTimeHours);
        }
      }
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  // Start live countdown based on limit time
  void _startCountdown(int hours) {
    _countdownTimer?.cancel();
    _remainingTime = Duration(hours: hours);

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingTime.inSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingTime = Duration.zero;
          limitUsed = 0;
        });
      } else {
        setState(() {
          _remainingTime -= const Duration(seconds: 1);
        });
      }
    });
  }

  String _formatDuration(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return "$h:$m:$s";
  }

  String _fmt(double v) {
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(2);
  }

  Future<void> _submitWithdraw() async {
    final phone = phoneController.text.trim();
    final amount = double.tryParse(amountController.text.trim()) ?? 0;

    if (phone.isEmpty || phone.length < 11) {
      UserMessage.show(context, "Enter valid mobile number", type: 'error');
      return;
    }
    if (amount < minWithdraw) {
      UserMessage.show(context, "Minimum withdraw amount ${_fmt(minWithdraw)}", type: 'error');
      return;
    }
    if (amount > winningBalance) {
      UserMessage.show(context, "Insufficient winning balance", type: 'error');
      return;
    }
    if (maxWithdraw > 0 && amount > maxWithdraw) {
      UserMessage.show(context, "Maximum withdraw amount ${_fmt(maxWithdraw)}", type: 'error');
      return;
    }
    if (limitUsed >= limitTotal) {
      UserMessage.show(context, "Daily withdrawal limit reached. Wait for countdown to finish.", type: 'error');
      return;
    }

    try {
      final res = await ApiClient.post("withdraw_request.php", {
        "method": selectedMethod,
        "mobile": phone,
        "amount": amount.toString(),
      });

      if (res['status'] == 'success') {
        if (mounted) {
          UserMessage.show(context, "Withdraw request submitted", type: 'success');
          phoneController.clear();
          amountController.clear();
          _restoreWithdrawCache();
    _loadWithdrawInfo();
        }
      } else {
        if (mounted) {
          UserMessage.show(context, (res['message'] ?? "Request failed").toString(), type: 'error');
        }
      }
    } catch (_) {
      if (mounted) {
        UserMessage.show(context, "Network error", type: 'error');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final remaining = (limitTotal - limitUsed).clamp(0, limitTotal);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: RefreshIndicator(
                color: AppTheme.primary,
                backgroundColor: const Color(0xFF0B0F1C),
                onRefresh: () async {
                  await _loadWithdrawInfo();
                },
                child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  // Header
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
                            const Text("Bangla", style: TextStyle(fontSize: 13, color: Colors.white70)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Winning Balance Card
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF111318),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: const BoxDecoration(
                            color: Color(0xFF0B5D3B),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.account_balance_wallet, color: Color(0xFF22C55E), size: 28),
                        ),
                        const SizedBox(height: 14),
                        const Text("Available Winning Balance",
                            style: TextStyle(color: Colors.white70, fontSize: 14)),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.account_balance_wallet, color: Color(0xFF22C55E), size: 22),
                            const SizedBox(width: 6),
                            Text("৳ ${_fmt(winningBalance)}",
                                style: const TextStyle(
                                    fontSize: 34, fontWeight: FontWeight.bold, color: Colors.white)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Withdraw Limit Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A3B2A),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF16A34A).withOpacity(0.4)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: const BoxDecoration(
                            color: Color(0xFF0E4D37),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.info_outline, color: Color(0xFF22C55E), size: 24),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Withdrawal Limit ($limitTimeHours hours)",
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                              const SizedBox(height: 2),
                              Text(
                                _remainingTime > Duration.zero
                                    ? "Next withdraw in ${_formatDuration(_remainingTime)}"
                                    : "Per $limitTimeHours hours",
                                style: const TextStyle(color: Colors.white60, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Text("$remaining/$limitTotal",
                            style: const TextStyle(
                                color: Color(0xFF22C55E), fontWeight: FontWeight.bold, fontSize: 22)),
                        const SizedBox(width: 6),
                        const Text("Remaining", style: TextStyle(color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Payment Method
                  const Row(
                    children: [
                      Icon(Icons.credit_card, color: Colors.white70, size: 20),
                      SizedBox(width: 8),
                      Text("Select Payment Method",
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF111318),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Row(
                      children: [
                        _methodTab("bKash", const Color(0xFFE91E63)),
                        _methodTab("Nagad", const Color(0xFFF57C00)),
                        _methodTab("Rocket", const Color(0xFF8E24AA)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Withdrawal Details
                  const Row(
                    children: [
                      Icon(Icons.receipt_long, color: Colors.white70, size: 20),
                      SizedBox(width: 8),
                      Text("Withdrawal Details",
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Mobile Number
                  const Row(
                    children: [
                      Icon(Icons.phone_android, color: Colors.white70, size: 18),
                      SizedBox(width: 8),
                      Text("Mobile Number", style: TextStyle(color: Colors.white70, fontSize: 14)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        width: 68,
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFF111318),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.primary.withOpacity(0.4)),
                        ),
                        child: const Text("+88",
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: phoneController,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(11),
                          ],
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: "01XXXXXXXXX",
                            hintStyle: const TextStyle(color: Colors.white38),
                            filled: true,
                            fillColor: const Color(0xFF111318),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: AppTheme.primary.withOpacity(0.4)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: AppTheme.primary),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Amount
                  const Row(
                    children: [
                      Icon(Icons.currency_exchange, color: Colors.white70, size: 18),
                      SizedBox(width: 8),
                      Text("Amount to Withdraw", style: TextStyle(color: Colors.white70, fontSize: 14)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: "Enter amount (Min: ${_fmt(minWithdraw)}, Max: ${_fmt(maxWithdraw)})",
                      hintStyle: const TextStyle(color: Colors.white38),
                      filled: true,
                      fillColor: const Color(0xFF111318),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppTheme.primary.withOpacity(0.4)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppTheme.primary),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Warning Box
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2A1508),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFD97706).withOpacity(0.6)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, color: Color(0xFFF59E0B), size: 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("MINIMUM WITHDRAW AMOUNT ${_fmt(minWithdraw)}.",
                                  style: const TextStyle(
                                      color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                              const SizedBox(height: 3),
                              const Text("Your request will be reviewed by admin.",
                                  style: TextStyle(color: Colors.white70, fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Submit
                  SizedBox(
                    height: 54,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1D4ED8),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _submitWithdraw,
                      icon: const Icon(Icons.account_balance_wallet),
                      label: const Text("Submit Withdraw Request",
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
      ),
    );
  }

  Widget _methodTab(String name, Color activeColor) {
    final bool active = selectedMethod == name;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => selectedMethod = name),
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? activeColor : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            name,
            style: TextStyle(
              color: active ? Colors.white : Colors.white60,
              fontWeight: active ? FontWeight.bold : FontWeight.normal,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}
