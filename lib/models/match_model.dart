class MatchModel {
  final int id;
  final int categoryId;
  final String title;
  final String matchDate;
  final double prizePool;
  final String matchType;
  final double entryFee;
  final double perKill;
  final String mapName;
  final String pov;
  final int totalSlots;
  final double prize1, prize2, prize3, prize4;
  final int joinedCount;
  final bool isJoined;

  MatchModel({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.matchDate,
    required this.prizePool,
    required this.matchType,
    required this.entryFee,
    required this.perKill,
    required this.mapName,
    required this.pov,
    required this.totalSlots,
    required this.prize1,
    required this.prize2,
    required this.prize3,
    required this.prize4,
    required this.joinedCount,
    required this.isJoined,
  });

  factory MatchModel.fromJson(Map<String, dynamic> j) {
    return MatchModel(
      id: int.tryParse("${j['id']}") ?? 0,
      categoryId: int.tryParse("${j['category_id']}") ?? 0,
      title: j['title'] ?? '',
      matchDate: j['match_date'] ?? '',
      prizePool: double.tryParse("${j['prize_pool']}") ?? 0,
      matchType: j['match_type'] ?? 'Solo',
      entryFee: double.tryParse("${j['entry_fee']}") ?? 0,
      perKill: double.tryParse("${j['per_kill']}") ?? 0,
      mapName: j['map_name'] ?? '',
      pov: j['pov'] ?? 'TPP',
      totalSlots: int.tryParse("${j['total_slots']}") ?? 0,
      prize1: double.tryParse("${j['prize_1']}") ?? 0,
      prize2: double.tryParse("${j['prize_2']}") ?? 0,
      prize3: double.tryParse("${j['prize_3']}") ?? 0,
      prize4: double.tryParse("${j['prize_4']}") ?? 0,
      joinedCount: int.tryParse("${j['joined_count']}") ?? 0,
      isJoined: (j['is_joined'] == 1 || j['is_joined'] == true || j['is_joined'] == "1"),
    );
  }
}
