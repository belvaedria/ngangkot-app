import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/education_repository.dart';
import '../../data/models/education_article.dart';
import 'education_state.dart';

class EducationCubit extends Cubit<EducationState> {
  EducationCubit({required this.repository}) : super(const EducationState());

  final EducationRepository repository;

  Future<void> initialize() async {
    if (state.initialized || state.isLoading) return;

    emit(state.copyWith(isLoading: true, clearStatusNote: true));

    final savedCategory = await repository.loadSavedCategory();
    final savedQuery = await repository.loadSavedQuery();
    final localResult = await repository.loadCachedOrSeed();
    if (isClosed) return;

    emit(
      state.copyWith(
        articles: localResult.articles,
        selectedCategory: _resolveCategoryForQuery(
          localResult.articles,
          savedCategory,
          savedQuery,
        ),
        query: savedQuery,
        dataSource: localResult.source,
        lastSync: localResult.lastSync,
        isLoading: false,
        isRefreshing: true,
        initialized: true,
      ),
    );

    final apiResult = await repository.fetchFromApi();
    if (isClosed) return;

    emit(
      state.copyWith(
        articles: apiResult.articles,
        selectedCategory: _resolveCategoryForQuery(
          apiResult.articles,
          state.selectedCategory,
          state.query,
        ),
        dataSource: apiResult.source,
        lastSync: apiResult.lastSync,
        isRefreshing: false,
        statusNote: apiResult.errorMessage,
        clearStatusNote: apiResult.errorMessage == null,
      ),
    );
  }

  Future<void> refresh() async {
    emit(state.copyWith(isRefreshing: true, clearStatusNote: true));
    final apiResult = await repository.fetchFromApi();
    if (isClosed) return;

    emit(
      state.copyWith(
        articles: apiResult.articles,
        selectedCategory: _resolveCategoryForQuery(
          apiResult.articles,
          state.selectedCategory,
          state.query,
        ),
        dataSource: apiResult.source,
        lastSync: apiResult.lastSync,
        isRefreshing: false,
        statusNote: apiResult.errorMessage,
        clearStatusNote: apiResult.errorMessage == null,
      ),
    );
  }

  Future<void> selectCategory(EducationCategory category) async {
    emit(state.copyWith(selectedCategory: category));
    await repository.saveSelectedCategory(category);
  }

  Future<void> updateQuery(String query) async {
    final previousCategory = state.selectedCategory;
    final nextCategory = _resolveCategoryForQuery(
      state.articles,
      previousCategory,
      query,
    );

    emit(state.copyWith(query: query, selectedCategory: nextCategory));
    await repository.saveSearchQuery(query);
    if (nextCategory != previousCategory) {
      await repository.saveSelectedCategory(nextCategory);
    }
  }

  Future<void> selectTopicChip(String keyword) async {
    await updateQuery(keyword);
  }

  Future<void> clearSearch() async {
    await updateQuery('');
  }

  void toggleFaq(String id) {
    final updated = Set<String>.from(state.expandedFaqIds);
    if (!updated.add(id)) {
      updated.remove(id);
    }
    emit(state.copyWith(expandedFaqIds: updated));
  }

  EducationCategory _resolveCategoryForQuery(
    List<EducationArticle> articles,
    EducationCategory current,
    String query,
  ) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return current;

    bool hasMatches(EducationCategory category) {
      return articles.any(
        (item) =>
            item.category == category &&
            (item.title.toLowerCase().contains(normalized) ||
                item.content.toLowerCase().contains(normalized)),
      );
    }

    if (hasMatches(current)) return current;

    for (final category in EducationCategory.values) {
      if (hasMatches(category)) {
        return category;
      }
    }

    return current;
  }
}
