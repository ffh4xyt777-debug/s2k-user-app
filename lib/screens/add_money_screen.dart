import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../core/api_client.dart';
import '../core/user_message.dart';

class AddMoneyScreen extends StatefulWidget {
  const AddMoneyScreen({super.key});

  @override
  State<AddMoneyScreen> createState() => _AddMoneyScreenState();
}

class _AddMoneyScreenState extends State<AddMoneyScreen> {
  String selectedMethod = "bKash";

  // Default amount 10
  final TextEditingController amountCtrl = TextEditingController();
  final TextEditingController txIdCtrl = TextEditingController();

  double minDeposit = 50;
  String bkashNumber = "";
  String bkashType = "Personal";
  String bkashTxType = "Send Money";
  String nagadNumber = "";
  String nagadType = "Personal";
  String nagadTxType = "Send Money";
  String rocketNumber = "";
  String rocketType = "Personal";
  String rocketTxType = "Send Money";

  bool submitting = false;

  final Map<String, Color> methodColors = {
    "bKash": const Color(0xFFE2136E),
    "Nagad": const Color(0xFFF57C00),
    "Rocket": const Color(0xFF8E24AA),
  };

  @override
  void initState() {
    super.initState();
    _restoreDepositCache();
    _loadDepositInfo();
  }

  @override
  void dispose() {
    amountCtrl.dispose();
    txIdCtrl.dispose();
    super.dispose();
  }

  // Load deposit info silently (no loading screen)
  Future<void> _restoreDepositCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString('cache_deposit_info');
      if (jsonStr != null) {
        final d = jsonDecode(jsonStr);
        if (mounted) setState(() {
          minDeposit = double.tryParse("\${d['min_deposit'] ?? 50}") ?? 50;
          bkashNumber = (d['bkash_number'] ?? '').toString();
          bkashType = (d['bkash_type'] ?? 'Personal').toString();
          bkashTxType = (d['bkash_tx_type'] ?? 'Send Money').toString();
          nagadNumber = (d['nagad_number'] ?? '').toString();
          nagadType = (d['nagad_type'] ?? 'Personal').toString();
          nagadTxType = (d['nagad_tx_type'] ?? 'Send Money').toString();
          rocketNumber = (d['rocket_number'] ?? '').toString();
          rocketType = (d['rocket_type'] ?? 'Personal').toString();
          rocketTxType = (d['rocket_tx_type'] ?? 'Send Money').toString();
        });
      }
    } catch (_) {}
  }

  Future<void> _saveDepositCache(Map<String, dynamic> res) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cache_deposit_info', jsonEncode(res));
    } catch (_) {}
  }

  Future<void> _loadDepositInfo() async {
    try {
      final res = await ApiClient.get("deposit_info.php");
      if (res['status'] == 'success') {
        if (!mounted) return;
        _saveDepositCache(res);
        setState(() {
          minDeposit = double.tryParse("${res['min_deposit'] ?? 50}") ?? 50;
          // Set amount field to admin configured min deposit
          amountCtrl.text = minDeposit.toInt().toString();
          bkashNumber = (res['bkash_number'] ?? '').toString();
          bkashType = (res['bkash_type'] ?? 'Personal').toString();
          bkashTxType = (res['bkash_tx_type'] ?? 'Send Money').toString();
          nagadNumber = (res['nagad_number'] ?? '').toString();
          nagadType = (res['nagad_type'] ?? 'Personal').toString();
          nagadTxType = (res['nagad_tx_type'] ?? 'Send Money').toString();
          rocketNumber = (res['rocket_number'] ?? '').toString();
          rocketType = (res['rocket_type'] ?? 'Personal').toString();
          rocketTxType = (res['rocket_tx_type'] ?? 'Send Money').toString();
        });
      }
    } catch (_) {}
  }

  String get currentNumber {
    if (selectedMethod == "bKash") return bkashNumber;
    if (selectedMethod == "Nagad") return nagadNumber;
    return rocketNumber;
  }

  String get currentTxType {
    if (selectedMethod == "bKash") return bkashTxType;
    if (selectedMethod == "Nagad") return nagadTxType;
    return rocketTxType;
  }

  String get currentType {
    if (selectedMethod == "bKash") return bkashType;
    if (selectedMethod == "Nagad") return nagadType;
    return rocketType;
  }

  Color get currentColor => methodColors[selectedMethod] ?? const Color(0xFFE2136E);

  void _copyNumber() {
    if (currentNumber.isEmpty) return;
    Clipboard.setData(ClipboardData(text: currentNumber));
    UserMessage.show(context, "Number copied", type: 'success');
  }

  Future<void> _submitVerify() async {
    final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
    final txId = txIdCtrl.text.trim();

    if (amount < minDeposit) {
      UserMessage.show(context, "Minimum deposit amount ${minDeposit.toInt()}", type: 'error');
      return;
    }
    if (txId.isEmpty) {
      UserMessage.show(context, "Enter Transaction ID", type: 'error');
      return;
    }

    setState(() => submitting = true);
    try {
      final res = await ApiClient.post("deposit_request.php", {
        "method": selectedMethod,
        "amount": amount.toString(),
        "transaction_id": txId,
      });

      if (res['status'] == 'success') {
        if (mounted) {
          UserMessage.show(context, "Deposit request submitted", type: 'success');
          txIdCtrl.clear();
          _restoreDepositCache();
    _loadDepositInfo();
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
    if (mounted) setState(() => submitting = false);
  }

  @override
  Widget build(BuildContext context) {
    final amount = amountCtrl.text.isEmpty ? "0" : amountCtrl.text;
    final color = currentColor;

    return Scaffold(
      backgroundColor: const Color(0xFF05070F),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppTheme.primary,
          backgroundColor: const Color(0xFF0B0F1C),
          onRefresh: () async {
            await _loadDepositInfo();
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              // Header
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF111726),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.primary.withOpacity(0.4)),
                      ),
                      child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                    ),
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        "Add Money",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
              const SizedBox(height: 20),

              // Amount Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    colors: [
                      color.withOpacity(0.22),
                      const Color(0xFF0B1024).withOpacity(0.9),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: AppTheme.primary.withOpacity(0.6), width: 1.4),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primary.withOpacity(0.15),
                      blurRadius: 16,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Amount to send",
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        Row(
                          children: [
                            Icon(Icons.info_outline, color: color, size: 15),
                            const SizedBox(width: 5),
                            Text(
                              "Send exactly this amount",
                              style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          "৳ ",
                          style: TextStyle(
                            color: color,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Expanded(
                          child: TextField(
                            controller: amountCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            onChanged: (_) => setState(() {}),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                            ),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Minimum deposit: ৳${minDeposit.toInt()}",
                      style: const TextStyle(color: Colors.white54, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Payment method tabs
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E1322),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.primary.withOpacity(0.4)),
                ),
                child: Row(
                  children: [
                    _methodTab("bKash"),
                    _methodTab("Nagad"),
                    _methodTab("Rocket"),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Main payment card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B0F1C),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.primary.withOpacity(0.55), width: 1.3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.5),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            selectedMethod,
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selectedMethod,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "$currentType Account",
                              style: const TextStyle(color: Colors.white54, fontSize: 11),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: color.withOpacity(0.4),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: Text(
                            currentTxType,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Number box
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            color,
                            color.withOpacity(0.75),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: color.withOpacity(0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Send money to this number",
                                  style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 11),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  currentNumber.isEmpty ? "Not set" : currentNumber,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _AnimatedCopyButton(onTap: _copyNumber),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Steps
                    _stepRow("1", "*247# dial or open $selectedMethod app", color),
                    const Divider(color: Colors.white10, height: 26),
                    _stepRow("2", "$currentTxType using the number above", color),
                    const Divider(color: Colors.white10, height: 26),
                    _stepRow("3", "Copy Transaction ID and press VERIFY", color),
                    const SizedBox(height: 20),

                    // Transaction ID field
                    TextField(
                      controller: txIdCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: "Transaction ID",
                        hintStyle: const TextStyle(color: Colors.white38),
                        prefixIcon: Icon(Icons.receipt_long, color: color),
                        filled: true,
                        fillColor: const Color(0xFF060913),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: AppTheme.primary.withOpacity(0.5)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: AppTheme.primary, width: 1.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Info box
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B0F1C),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.primary.withOpacity(0.25)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.verified_user, color: color, size: 20),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        "Your deposit is added to the wallet once the Transaction ID is verified.",
                        style: TextStyle(color: Colors.white60, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Verify button
              SizedBox(
                height: 56,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD91E1E),
                    foregroundColor: Colors.white,
                    elevation: 6,
                    shadowColor: const Color(0xFFD91E1E).withOpacity(0.6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: submitting ? null : _submitVerify,
                  icon: submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Icon(Icons.verified_user),
                  label: const Text(
                    "VERIFY",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _methodTab(String name) {
    final bool active = selectedMethod == name;
    final Color color = methodColors[name] ?? Colors.pink;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => selectedMethod = name),
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: color.withOpacity(0.45),
                      blurRadius: 10,
                    ),
                  ]
                : null,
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

  Widget _stepRow(String num, String text, Color color) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: color.withOpacity(0.4), blurRadius: 6),
            ],
          ),
          child: Text(
            num,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        ),
      ],
    );
  }
}

class _AnimatedCopyButton extends StatefulWidget {
  final VoidCallback onTap;
  const _AnimatedCopyButton({required this.onTap});

  @override
  State<_AnimatedCopyButton> createState() => _AnimatedCopyButtonState();
}

class _AnimatedCopyButtonState extends State<_AnimatedCopyButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
      lowerBound: 0.9,
      upperBound: 1.0,
      value: 1.0,
    );
    _scale = _ctrl;
  }

  void _down(_) => _ctrl.reverse();
  void _up(_) {
    _ctrl.forward();
    widget.onTap();
  }
  void _cancel() => _ctrl.forward();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _down,
      onTapUp: _up,
      onTapCancel: _cancel,
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppTheme.primary.withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.primary.withOpacity(0.5)),
          ),
          child: Icon(Icons.copy, size: 16, color: AppTheme.primary),
        ),
      ),
    );
  }
}
