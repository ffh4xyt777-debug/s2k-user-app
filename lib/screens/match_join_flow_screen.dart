import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../core/user_message.dart';

class MatchJoinFlowScreen extends StatefulWidget {
  final int matchId;
  final int? totalSlotsHint;
  final int? groupSizeHint;
  final double? entryFeeHint;
  final String? matchTypeHint;
  const MatchJoinFlowScreen({
    super.key,
    required this.matchId,
    this.totalSlotsHint,
    this.groupSizeHint,
    this.entryFeeHint,
    this.matchTypeHint,
  });

  @override
  State<MatchJoinFlowScreen> createState() => _MatchJoinFlowScreenState();
}

class _MatchJoinFlowScreenState extends State<MatchJoinFlowScreen> {
  int step = 1;
  bool loading = true;

  Map<String, dynamic>? match;
  Map<String, dynamic>? category;

  List<int> bookedSlots = [];
  int groupSize = 1;
  int totalSlots = 0;
  String matchType = 'Solo';
  int autoSlot = 0;
  double entryFee = 0;

  int? selectedGroup;
  List<int> selectedSlots = [];
  final Map<int, TextEditingController> ignCtrls = {};

  double balance = 0;
  double winningBalance = 0;

  bool agree = false;
  bool checking = false;
  String balanceError = '';

  @override
  void initState() {
    super.initState();
    if (widget.totalSlotsHint != null && widget.totalSlotsHint! > 0) {
      totalSlots = widget.totalSlotsHint!;
      loading = false;
    }
    if (widget.groupSizeHint != null && widget.groupSizeHint! > 0) {
      groupSize = widget.groupSizeHint!;
    }
    if (widget.entryFeeHint != null && widget.entryFeeHint! > 0) {
      entryFee = widget.entryFeeHint!;
    }
    if (widget.matchTypeHint != null && widget.matchTypeHint!.isNotEmpty) {
      matchType = widget.matchTypeHint!;
    }
    _load();
  }

  @override
  void dispose() {
    for (final c in ignCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  int _asInt(dynamic v, {int fallback = 0}) {
    // ignore: avoid_print
    print("_ASINT_INPUT: value=$v type=${v.runtimeType}");
    if (v is int) return v;
    if (v is num) return v.toInt();
    final parsed = int.tryParse('$v') ?? double.tryParse('$v')?.toInt() ?? fallback;
    // ignore: avoid_print
    print("_ASINT_PARSED: $parsed");
    return parsed;
  }

  double _asDouble(dynamic v, {double fallback = 0}) {
    if (v is num) return v.toDouble();
    return double.tryParse('$v') ?? fallback;
  }

  Future<void> _load() async {
    setState(() => loading = true);

    // CLIENT-SIDE LOGIN CHECK (server still enforces auth)
    if (ApiClient.userId == null || ApiClient.token == null || ApiClient.token!.isEmpty) {
      if (mounted) {
        setState(() => loading = false);
        UserMessage.show(context, "Please login first", type: 'error');
        Navigator.pop(context);
      }
      return;
    }

    try {
      final res = await ApiClient.get("match_details.php?match_id=${widget.matchId}");

      // DBG (only status/message/total - NO token)
      // ignore: avoid_print
      print("DETAILS_RES: status=${res['status']} msg=${res['message']} total=${res['match']?['total_slots']}");

      // If server rejects auth (expired/invalid token), stop and ask to login again
      if (res['status'] != 'success' &&
          (res['message'] ?? '').toString().toLowerCase().contains('unauthorized')) {
        if (mounted) {
          setState(() => loading = false);
          UserMessage.show(context, "Session expired. Please login again", type: 'error');
          Navigator.pop(context);
        }
        return;
      }
      final info = await ApiClient.get("info.php");

      if (res['status'] == 'success') {
        match = Map<String, dynamic>.from(res['match'] ?? {});
        category = Map<String, dynamic>.from(res['category'] ?? {});

        bookedSlots = (res['booked_slots'] ?? [])
            .map<int>((e) => _asInt(e))
            .where((e) => e > 0)
            .toList();

        groupSize = _asInt(res['group_size'], fallback: 1);
        if (groupSize < 1) groupSize = 1;

        totalSlots = _asInt(match!['total_slots']);
        matchType = '${match!['match_type'] ?? 'Solo'}';
        autoSlot = _asInt(match!['auto_slot']);
        entryFee = _asDouble(match!['entry_fee']);
      }

      if (info['status'] == 'success' && info['user'] != null) {
        balance = _asDouble(info['user']['balance']);
        winningBalance = _asDouble(info['user']['winning_balance']);
      }

      // Auto slot: skip step 1 and assign first fully available group
      if (autoSlot == 1 && totalSlots > 0 && groupSize >= 1) {
        final taken = bookedSlots.toSet();
        bool assigned = false;

        for (int start = 1; start <= totalSlots; start += groupSize) {
          final grp = <int>[];
          for (int j = 0; j < groupSize; j++) {
            final s = start + j;
            if (s <= totalSlots && !taken.contains(s)) grp.add(s);
          }
          if (grp.length == groupSize) {
            selectedGroup = (start - 1) ~/ groupSize;
            selectedSlots = grp;
            for (final s in selectedSlots) {
              ignCtrls.putIfAbsent(s, () => TextEditingController());
            }
            assigned = true;
            break;
          }
        }

        if (assigned) step = 2;
      }
    } catch (_) {}

    if (mounted) setState(() => loading = false);
  }

  int get requiredCount => selectedSlots.length;
  double get requiredFee => entryFee * requiredCount;
  double get totalBalance => balance + winningBalance;

  void _pickSlot(int slot, int groupIdx) {
    if (checking) return;
    if (bookedSlots.contains(slot)) return;

    setState(() {
      balanceError = '';

      if (selectedGroup != null && selectedGroup != groupIdx) {
        selectedGroup = null;
        selectedSlots.clear();
        for (final c in ignCtrls.values) {
          c.dispose();
        }
        ignCtrls.clear();
      }

      selectedGroup = groupIdx;

      if (selectedSlots.contains(slot)) {
        selectedSlots.remove(slot);
      } else {
        if (selectedSlots.length < groupSize) {
          selectedSlots.add(slot);
        } else {
          UserMessage.show(
            context,
            "Maximum $groupSize slot(s) for this match",
            type: 'error',
          );
        }
      }

      selectedSlots.sort();

      for (final s in selectedSlots) {
        ignCtrls.putIfAbsent(s, () => TextEditingController());
      }

      final keep = selectedSlots.toSet();
      final toRemove = ignCtrls.keys.where((k) => !keep.contains(k)).toList();
      for (final k in toRemove) {
        ignCtrls.remove(k)?.dispose();
      }
    });
  }

  void _goToNames() {
    if (selectedSlots.isEmpty) {
      UserMessage.show(context, "Please select at least one slot", type: 'error');
      return;
    }

    setState(() {
      step = 2;
      balanceError = '';
    });
  }

  Future<void> _checkBalanceNext() async {
    for (final s in selectedSlots) {
      final v = ignCtrls[s]?.text.trim() ?? '';
      if (v.isEmpty) {
        UserMessage.show(context, "Enter player name for Slot $s", type: 'error');
        return;
      }
      if (v.length > 20) {
        UserMessage.show(
          context,
          "Player name max 20 characters (Slot $s)",
          type: 'error',
        );
        return;
      }
    }

    setState(() {
      checking = true;
      balanceError = '';
    });

    try {
      final slotsPayload = selectedSlots
          .map((s) => {"slot": s, "ign": ignCtrls[s]!.text.trim()})
          .toList();

      final res = await ApiClient.post("match_join.php", {
        "match_id": widget.matchId,
        "slots": slotsPayload,
        "check_only": true,
      });

      if (res['status'] == 'success') {
        if (mounted) {
          setState(() {
            step = 3;
            agree = false;
          });
        }
      } else {
        final msg = (res['message'] ?? 'Insufficient balance').toString();
        if (mounted) {
          setState(() => balanceError = msg);
          UserMessage.show(context, msg, type: 'error');
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => balanceError = "Network error. Please try again.");
        UserMessage.show(context, "Network error", type: 'error');
      }
    }

    if (mounted) setState(() => checking = false);
  }

  Future<void> _confirmJoin() async {
    if (!agree) {
      UserMessage.show(context, "Please agree to the rules first", type: 'error');
      return;
    }

    setState(() => checking = true);

    try {
      final slotsPayload = selectedSlots
          .map((s) => {"slot": s, "ign": ignCtrls[s]!.text.trim()})
          .toList();

      final res = await ApiClient.post("match_join.php", {
        "match_id": widget.matchId,
        "slots": slotsPayload,
        "check_only": false,
      });

      if (mounted) {
        UserMessage.show(
          context,
          (res['message'] ?? 'Done').toString(),
          type: res['status'] == 'success' ? 'success' : 'error',
        );
      }

      if (res['status'] == 'success' && mounted) {
        Navigator.pop(context, true);
      }
    } catch (_) {
      if (mounted) UserMessage.show(context, "Network error", type: 'error');
    }

    if (mounted) setState(() => checking = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: loading
            ? Center(child: CircularProgressIndicator(color: AppTheme.primary))
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            if (checking) return;
                            if (step > 1) {
                              setState(() {
                                step = step - 1;
                                balanceError = '';
                              });
                            } else {
                              Navigator.pop(context);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white24),
                            ),
                            child: const Icon(
                              Icons.arrow_back,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(child: _stepIndicator()),
                      ],
                    ),
                  ),
                  Expanded(
                    child: step == 1
                        ? _slotStep()
                        : step == 2
                            ? _namesStep()
                            : _rulesStep(),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _stepIndicator() {
    return Row(
      children: List.generate(3, (i) {
        final idx = i + 1;
        final active = step >= idx;

        return Expanded(
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active ? AppTheme.primary : const Color(0xFF1A1A1A),
                ),
                child: step > idx
                    ? const Icon(Icons.check, color: Colors.white, size: 16)
                    : Text(
                        "$idx",
                        style: TextStyle(
                          color: active ? Colors.white : Colors.white54,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
              if (i < 2)
                Expanded(
                  child: Container(
                    height: 2,
                    color: active ? AppTheme.primary : Colors.white12,
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }

  Widget _slotStep() {
    final groups = <int, List<int>>{};
    for (int s = 1; s <= totalSlots; s++) {
      final g = (s - 1) ~/ groupSize;
      groups.putIfAbsent(g, () => []).add(s);
    }

    return Column(
      children: [
        Expanded(
          child: totalSlots <= 0
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        "No slots available for this match",
                        style: TextStyle(color: Colors.white54),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "DBG: total=$totalSlots | raw=${match?['total_slots']} | type=${match?['total_slots'].runtimeType} | group=$groupSize",
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.amber, fontSize: 12),
                      ),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    const SizedBox(height: 10),
                    const Text(
                      "Select Your Slot",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      groupSize == 1
                          ? "Pick a slot to secure your position"
                          : "Pick 1 to $groupSize slots from the same group",
                      style: const TextStyle(color: Colors.white54, fontSize: 13),
                    ),
                    const SizedBox(height: 20),
                    if (groupSize == 1)
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 5,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 1,
                        ),
                        itemCount: totalSlots,
                        itemBuilder: (_, i) {
                          final s = i + 1;
                          final taken = bookedSlots.contains(s);
                          final selected = selectedSlots.contains(s);

                          return GestureDetector(
                            onTap: () => _pickSlot(s, i),
                            child: Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: taken
                                    ? const Color(0xFF3A1212)
                                    : selected
                                        ? AppTheme.primary
                                        : const Color(0xFF0E0E0E),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: taken
                                      ? Colors.redAccent.withOpacity(0.6)
                                      : selected
                                          ? AppTheme.primary
                                          : Colors.white12,
                                ),
                              ),
                              child: Text(
                                "$s",
                                style: TextStyle(
                                  color: taken ? Colors.redAccent : Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          );
                        },
                      )
                    else
                      ...groups.entries.map((e) {
                        final gIdx = e.key;
                        final slots = e.value;
                        final groupSelected = selectedGroup == gIdx;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF141414),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: groupSelected
                                  ? AppTheme.primary.withOpacity(0.6)
                                  : Colors.white10,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                "${gIdx + 1}",
                                style: const TextStyle(
                                  color: Colors.white38,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: slots.map((s) {
                                  final taken = bookedSlots.contains(s);
                                  final selected = selectedSlots.contains(s);

                                  return Expanded(
                                    child: GestureDetector(
                                      onTap: () => _pickSlot(s, gIdx),
                                      child: Container(
                                        height: 56,
                                        margin: const EdgeInsets.symmetric(horizontal: 4),
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: taken
                                              ? const Color(0xFF3A1212)
                                              : selected
                                                  ? AppTheme.primary
                                                  : Colors.black,
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(
                                            color: taken
                                                ? Colors.redAccent.withOpacity(0.6)
                                                : selected
                                                    ? AppTheme.primary
                                                    : Colors.white12,
                                          ),
                                        ),
                                        child: Text(
                                          "$s",
                                          style: TextStyle(
                                            color: taken
                                                ? Colors.redAccent
                                                : Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        );
                      }),
                    const SizedBox(height: 10),
                  ],
                ),
        ),
        _nextButton(
          "Next",
          (selectedSlots.isEmpty || checking || totalSlots <= 0) ? null : _goToNames,
        ),
      ],
    );
  }

  Widget _namesStep() {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              const SizedBox(height: 10),
              const Text(
                "Enter Player Names",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                "Ensure names match your in-game ID",
                style: TextStyle(color: Colors.white54, fontSize: 13),
              ),
              const SizedBox(height: 20),
              ...selectedSlots.map((s) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Slot $s",
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: ignCtrls[s],
                          maxLength: 20,
                          enabled: !checking,
                          style: const TextStyle(color: Colors.white),
                          onChanged: (_) {
                            if (balanceError.isNotEmpty) {
                              setState(() => balanceError = '');
                            }
                          },
                          decoration: InputDecoration(
                            hintText: "Enter Player name for Slot $s",
                            hintStyle: const TextStyle(color: Colors.white38),
                            counterStyle: const TextStyle(color: Colors.white38),
                            filled: true,
                            fillColor: const Color(0xFF141414),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Colors.white12),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: AppTheme.primary),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF141414),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: Color(0xFF0B1A3A),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.account_balance_wallet,
                        color: AppTheme.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Your Balance",
                            style: TextStyle(color: Colors.white54, fontSize: 12),
                          ),
                          Text(
                            "${totalBalance.toStringAsFixed(0)} TK",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            "Required: ${requiredFee.toStringAsFixed(0)} TK",
                            style: TextStyle(color: AppTheme.primary, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (balanceError.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3D1414),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.redAccent.withOpacity(0.6)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.redAccent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          balanceError,
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
            ],
          ),
        ),
        _nextButton(
          checking ? "Checking..." : "Next",
          checking ? null : _checkBalanceNext,
        ),
      ],
    );
  }

  Widget _rulesStep() {
    final rules = (category?['rules'] ?? '').toString();

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              const SizedBox(height: 10),
              Text(
                "${category?['title'] ?? 'Match'} Rules",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF141414),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  rules.isEmpty
                      ? "1. No cheating or hacking.\n2. Join room on time.\n3. Follow admin instructions."
                      : rules,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    height: 1.6,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              GestureDetector(
                onTap: checking ? null : () => setState(() => agree = !agree),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: agree ? AppTheme.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: agree ? AppTheme.primary : Colors.white38,
                          width: 1.5,
                        ),
                      ),
                      child: agree
                          ? const Icon(Icons.check, size: 16, color: Colors.white)
                          : null,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        "I have read and agree to all rules",
                        style: TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
        _nextButton(
          checking ? "Joining..." : "JOIN",
          (agree && !checking) ? _confirmJoin : null,
        ),
      ],
    );
  }

  Widget _nextButton(String label, VoidCallback? onTap) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primary,
            disabledBackgroundColor: AppTheme.primary.withOpacity(0.35),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          onPressed: onTap,
          child: Text(
            label,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}
