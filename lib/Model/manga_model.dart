class MangaModel {
  const MangaModel({
    required this.id,
    required this.title,
    required this.description,
    this.author,
    this.coverImageUrl,
    this.status,
    this.genre,
    this.rating,
    this.chapterCount,
    this.createdAt,
  });

  final int id;
  final String title;
  final String description;
  final String? author;
  final String? coverImageUrl;
  final String? status;
  final String? genre;
  final double? rating;
  final int? chapterCount;
  final String? createdAt;

  String get subtitleLabel {
    if (genre != null && genre!.trim().isNotEmpty) return genre!.trim();
    if (author != null && author!.trim().isNotEmpty) return author!.trim();
    if (description.trim().isNotEmpty) return description.trim();
    return 'Manga';
  }

  factory MangaModel.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic value, {int fallback = 0}) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? fallback;
      return fallback;
    }

    double? parseDouble(dynamic value) {
      if (value is double) return value;
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value);
      return null;
    }

    return MangaModel(
      id: parseInt(json['id']),
      title: (json['title'] ?? 'Untitled').toString(),
      description: (json['description'] ?? '').toString(),
      author: json['author']?.toString(),
      coverImageUrl: json['coverImageUrl']?.toString(),
      status: json['status']?.toString(),
      genre: json['genre']?.toString(),
      rating: parseDouble(json['rating']),
      chapterCount: json['chapterCount'] != null
          ? parseInt(json['chapterCount'])
          : null,
      createdAt: json['createdAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      if (author != null) 'author': author,
      if (coverImageUrl != null) 'coverImageUrl': coverImageUrl,
      if (status != null) 'status': status,
      if (genre != null) 'genre': genre,
      if (rating != null) 'rating': rating,
      if (chapterCount != null) 'chapterCount': chapterCount,
      if (createdAt != null) 'createdAt': createdAt,
    };
  }
}
