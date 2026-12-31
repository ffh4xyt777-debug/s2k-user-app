import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/match_model.dart';
import 'match_details_screen.dart';

class MatchesListScreen extends StatefulWidget {
  final int categoryId;
  final String categoryTitle;
  const MatchesListScreen({super.key, required this.categoryId, required this.categoryTitle});

  @override
  State<MatchesListScreen> createState() => _MatchesListScreenState();
}

class _MatchesListScreenState extends State<MatchesListScreen> {
  List<MatchModel> list = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final res = await ApiClient.get("matches_list.php?category_id=${widget.categoryId}");
      if (res['status'] == 'success') {
        list = (res['data'] ?? []).map<MatchModel>((e) => MatchModel.fromJson(e)).toList();
      }
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        title: Text(widget.categoryTitle, style: const TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : list.isEmpty
              ? const Center(child: Text("No matches available", style: TextStyle(color: Colors.white54)))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppTheme.primary,
                  backgroundColor: AppTheme.card,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final m = list[i];
                      return GestureDetector(
                        onTap: () async {
                          await Navigator.push(context, MaterialPageRoute(builder: (_) => MatchDetailsScreen(matchId: m.id)));
                          _load();
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.card,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppTheme.primary.withOpacity(0.25)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(m.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                    decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(6)),
                                    child: Text("#${m.id}", style: const TextStyle(color: Colors.white70, fontSize: 10)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(m.matchDate, style: TextStyle(color: AppTheme.primary, fontSize: 12, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(child: _stat("PRIZE", "${m.prizePool.toStringAsFixed(0)} TK", Colors.amber)),
                                  Expanded(child: _stat("TYPE", m.matchType, AppTheme.primary)),
                                  Expanded(child: _stat("FEE", "${m.entryFee.toStringAsFixed(0)} TK", Colors.greenAccent)),
                                  Expanded(child: _stat("MAP", m.mapName, Colors.cyanAccent)),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(child: Text("Joined: ${m.joinedCount}/${m.totalSlots}", style: const TextStyle(color: Colors.white54, fontSize: 11))),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: m.isJoined ? Colors.green : AppTheme.primary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                    ),
                                    onPressed: () async {
                                      await Navigator.push(context, MaterialPageRoute(builder: (_) => MatchDetailsScreen(matchId: m.id)));
                                      _load();
                                    },
                                    child: Text(m.isJoined ? "JOINED" : "JOIN", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  Widget _stat(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 9)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12), overflow: TextOverflow.ellipsis),
      ],
    );
  }
}
