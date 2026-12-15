enum EducationCategory {
  tips('Tips'),
  panduan('Panduan'),
  faq('FAQ');

  const EducationCategory(this.label);
  final String label;

  String get apiValue => name;

  static EducationCategory fromString(String? value) {
    final normalized = (value ?? '').trim().toLowerCase();
    return EducationCategory.values.firstWhere(
      (item) => item.name == normalized,
      orElse: () => EducationCategory.tips,
    );
  }
}

class EducationArticle {
  const EducationArticle({
    required this.id,
    required this.title,
    required this.content,
    required this.category,
    this.targetLabel,
    this.imageUrl,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String content;
  final EducationCategory category;
  final String? targetLabel;
  final String? imageUrl;
  final String? updatedAt;

  factory EducationArticle.fromJson(Map<String, dynamic> json) {
    return EducationArticle(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      category: EducationCategory.fromString(json['category']?.toString()),
      targetLabel: json['target_label']?.toString(),
      imageUrl: json['image_url']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'category': category.apiValue,
      'target_label': targetLabel,
      'image_url': imageUrl,
      'updated_at': updatedAt,
    };
  }

  factory EducationArticle.fromDbMap(Map<String, dynamic> map) {
    return EducationArticle(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      content: (map['content'] ?? '').toString(),
      category: EducationCategory.fromString(map['category']?.toString()),
      targetLabel: map['target_label']?.toString(),
      imageUrl: map['image_url']?.toString(),
      updatedAt: map['updated_at']?.toString(),
    );
  }

  Map<String, dynamic> toDbMap(int sortOrder) {
    return {
      'id': id,
      'title': title,
      'content': content,
      'category': category.apiValue,
      'target_label': targetLabel,
      'image_url': imageUrl,
      'updated_at': updatedAt,
      'sort_order': sortOrder,
    };
  }
}
