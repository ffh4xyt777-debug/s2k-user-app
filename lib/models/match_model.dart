class MatchModel {
  final int id;
  final int categoryId;
  final int subCategoryId;
  final String title;
  final String matchDate;
  final double prizePool;
  final String matchType;
  final double entryFee;
  final double perKill;
  final String mapName;
  final String pov;
  final int totalSlots;
  final double prize1, prize2, prize3, prize4, prize5;
  final int autoSlot;
  final int joinedCount;
  final bool isJoined;
  final String categoryTitle;
  final String categoryImage;
  final String roomId;
  final String roomPassword;

  MatchModel({
    required this.id,
    required this.categoryId,
    required this.subCategoryId,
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
    required this.prize5,
    required this.autoSlot,
    required this.joinedCount,
    required this.isJoined,
    required this.categoryTitle,
    required this.categoryImage,
    required this.roomId,
    required this.roomPassword,
  });

  factory MatchModel.fromJson(Map<String, dynamic> j) {
    return MatchModel(
      id: int.tryParse("${j['id']}") ?? 0,
      categoryId: int.tryParse("${j['category_id']}") ?? 0,
      subCategoryId: int.tryParse("${j['sub_category_id']}") ?? 0,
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
      prize5: double.tryParse("${j['prize_5']}") ?? 0,
      autoSlot: int.tryParse("${j['auto_slot']}") ?? 0,
      joinedCount: int.tryParse("${j['joined_count']}") ?? 0,
      isJoined: (j['is_joined'] == 1 || j['is_joined'] == true || j['is_joined'] == "1"),
      categoryTitle: j['category_title'] ?? '',
      categoryImage: j['category_image'] ?? j['image_url'] ?? '',
      roomId: j['room_id'] ?? '',
      roomPassword: j['room_password'] ?? '',
    );
  }
}

class CategoryModel {
  final int id;
  final String title;
  final String imageUrl;
  final String section;
  final int matchCount;

  CategoryModel({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.section,
    required this.matchCount,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> j) {
    return CategoryModel(
      id: int.tryParse("${j['id']}") ?? 0,
      title: j['title'] ?? '',
      imageUrl: j['image_url'] ?? '',
      section: j['section'] ?? 'BR',
      matchCount: int.tryParse("${j['match_count']}") ?? 0,
    );
  }
}
