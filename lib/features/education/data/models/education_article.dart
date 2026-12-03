enum EducationCategory {
  tips('Tips'),
  panduan('Panduan'),
  faq('FAQ');

  const EducationCategory(this.label);
  final String label;
}

class EducationArticle {
  const EducationArticle({
    required this.id,
    required this.title,
    required this.content,
    required this.category,
  });

  final String id;
  final String title;
  final String content;
  final EducationCategory category;
}
