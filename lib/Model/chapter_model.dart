class ChapterModel {
  const ChapterModel({
    required this.id,
    required this.mangaId,
    required this.chapterNumber,
    required this.title,
  });

  final int id;
  final int mangaId;
  final int chapterNumber;
  final String title;

  factory ChapterModel.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic value, {int fallback = 0}) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? fallback;
      return fallback;
    }

    return ChapterModel(
      id: parseInt(json['id']),
      mangaId: parseInt(json['mangaId']),
      chapterNumber: parseInt(json['chapterNumber'], fallback: 1),
      title: (json['title'] ?? 'Chapter').toString(),
    );
  }
}
