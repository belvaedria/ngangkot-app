import '../../data/education_repository.dart';
import '../../data/models/education_article.dart';

class EducationState {
  const EducationState({
    this.articles = const [],
    this.selectedCategory = EducationCategory.tips,
    this.query = '',
    this.isLoading = false,
    this.isRefreshing = false,
    this.dataSource = EducationDataSource.seed,
    this.lastSync,
    this.expandedFaqIds = const {},
    this.statusNote,
    this.initialized = false,
  });

  final List<EducationArticle> articles;
  final EducationCategory selectedCategory;
  final String query;
  final bool isLoading;
  final bool isRefreshing;
  final EducationDataSource dataSource;
  final DateTime? lastSync;
  final Set<String> expandedFaqIds;
  final String? statusNote;
  final bool initialized;

  List<EducationArticle> get filteredArticles {
    final normalizedQuery = query.trim().toLowerCase();
    return articles.where((article) {
      if (article.category != selectedCategory) return false;
      if (normalizedQuery.isEmpty) return true;
      return article.title.toLowerCase().contains(normalizedQuery) ||
          article.content.toLowerCase().contains(normalizedQuery);
    }).toList();
  }

  EducationState copyWith({
    List<EducationArticle>? articles,
    EducationCategory? selectedCategory,
    String? query,
    bool? isLoading,
    bool? isRefreshing,
    EducationDataSource? dataSource,
    DateTime? lastSync,
    bool clearLastSync = false,
    Set<String>? expandedFaqIds,
    String? statusNote,
    bool clearStatusNote = false,
    bool? initialized,
  }) {
    return EducationState(
      articles: articles ?? this.articles,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      query: query ?? this.query,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      dataSource: dataSource ?? this.dataSource,
      lastSync: clearLastSync ? null : (lastSync ?? this.lastSync),
      expandedFaqIds: expandedFaqIds ?? this.expandedFaqIds,
      statusNote: clearStatusNote ? null : (statusNote ?? this.statusNote),
      initialized: initialized ?? this.initialized,
    );
  }
}
