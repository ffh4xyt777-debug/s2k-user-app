import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api_client.dart';
import '../core/theme.dart';

class MatchRulesScreen extends StatefulWidget {
  const MatchRulesScreen({super.key});

  @override
  State<MatchRulesScreen> createState() => _MatchRulesScreenState();
}

class _MatchRulesScreenState extends State<MatchRulesScreen> {
  static const String _cacheKey = "cached_match_rules_v1";

  List<dynamic> categories = [];
  bool loading = true;
  bool _fromCache = false;
  int selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // 1) Load cached rules instantly (no spinner if cache exists)
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List && decoded.isNotEmpty) {
          categories = decoded;
          loading = false;
          _fromCache = true;
          if (mounted) setState(() {});
        }
      }
    } catch (_) {}

    // 2) Refresh from server in background
    await _refreshFromServer(silent: _fromCache);
  }

  Future<void> _refreshFromServer({bool silent = false}) async {
    if (!silent && mounted) setState(() => loading = true);
    try {
      final res = await ApiClient.get("home_data.php");
      if (res['status'] == 'success') {
        final Map<String, dynamic> cats =
            Map<String, dynamic>.from(res['categories'] ?? {});
        final List<dynamic> flat = [];
        cats.forEach((section, list) {
          if (list is List) {
            for (final c in list) {
              flat.add(c);
            }
          }
        });
        if (flat.isNotEmpty) {
          categories = flat;
          if (selectedIndex >= categories.length) selectedIndex = 0;
          // Save to cache
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(_cacheKey, jsonEncode(categories));
          } catch (_) {}
        }
      }
    } catch (_) {}
    if (mounted) {
      setState(() {
        loading = false;
      });
    }
  }

  Future<void> _manualRefresh() async {
    await _refreshFromServer(silent: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        title: const Text(
          "MATCH RULES",
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.0),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            onPressed: _manualRefresh,
            icon: const Icon(Icons.refresh, color: Colors.white70),
          ),
        ],
      ),
      body: categories.isEmpty && loading
          ? Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : categories.isEmpty
              ? const Center(
                  child: Text("No rules available",
                      style: TextStyle(color: Colors.white54)),
                )
              : Column(
                  children: [
                    SizedBox(
                      height: 48,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: categories.length,
                        itemBuilder: (_, i) {
                          final c = categories[i];
                          final title = "${c['title'] ?? ''}";
                          final selected = selectedIndex == i;
                          return GestureDetector(
                            onTap: () => setState(() => selectedIndex = i),
                            child: Container(
                              alignment: Alignment.center,
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(
                                color: Colors.transparent,
                                border: Border(
                                  bottom: BorderSide(
                                    color: selected
                                        ? AppTheme.primary
                                        : Colors.transparent,
                                    width: 2.5,
                                  ),
                                ),
                              ),
                              child: Text(
                                title,
                                style: TextStyle(
                                  color: selected
                                      ? AppTheme.primary
                                      : Colors.white60,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const Divider(color: Colors.white12, height: 1),
                    Expanded(child: _buildRulesBody()),
                  ],
                ),
    );
  }

  Widget _buildRulesBody() {
    if (categories.isEmpty) {
      return const Center(
        child: Text("No rules available",
            style: TextStyle(color: Colors.white54)),
      );
    }

    final c = categories[selectedIndex];
    final title = "${c['title'] ?? ''}";
    final rules = "${c['rules'] ?? ''}".trim();

    if (rules.isEmpty) {
      return const Center(
        child: Text("No rules available",
            style: TextStyle(color: Colors.white54)),
      );
    }

    return RefreshIndicator(
      onRefresh: _manualRefresh,
      color: AppTheme.primary,
      backgroundColor: AppTheme.card,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF10161D),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Column(
                  children: [
                    const Text("⚠️", style: TextStyle(fontSize: 26)),
                    const SizedBox(height: 4),
                    Text(
                      '"CMFF CLUB" $title',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Match Rules & Conditions",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text("⚠️", style: TextStyle(fontSize: 26)),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                rules,
                style: const TextStyle(
                    color: Colors.white70, fontSize: 14, height: 1.6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
