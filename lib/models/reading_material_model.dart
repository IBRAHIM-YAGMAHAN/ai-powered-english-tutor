class ReadingMaterial {
  final String id;
  final String title;
  final String type;
  final String? level;
  final String? coverUrl;
  final String? category;
  final String? contentUrl;

  // ✅ YENİ
  final String? content; // book için direkt metin
  final Map<String, dynamic>? levels; // news için A1/B1/C1 map

  ReadingMaterial({
    required this.id,
    required this.title,
    required this.type,
    this.level,
    this.coverUrl,
    this.category,
    this.contentUrl,
    this.content,
    this.levels,
  });

  factory ReadingMaterial.fromFirestore(Map<String, dynamic> data, String documentId) {
    return ReadingMaterial(
      id: documentId,
      title: data['title'] ?? 'Başlıksız',
      type: data['type'] ?? 'book',
      level: data['level'],
      coverUrl: data['coverUrl'],
      category: data['category'],
      contentUrl: data['contentUrl'],
      content: data['content'],
      levels: (data['levels'] is Map) ? Map<String, dynamic>.from(data['levels']) : null,
    );
  }
}
