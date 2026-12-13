import '../../../core/network/api_client.dart';
import 'education_local_storage.dart';
import 'education_seed.dart';
import 'models/education_article.dart';

enum EducationDataSource { api, localCache, seed }

class EducationLoadResult {
  const EducationLoadResult({
    required this.articles,
    required this.source,
    this.lastSync,
    this.errorMessage,
  });

  final List<EducationArticle> articles;
  final EducationDataSource source;
  final DateTime? lastSync;
  final String? errorMessage;
}

class EducationRepository {
  EducationRepository({
    required this.apiClient,
    EducationLocalStorage? localStorage,
  }) : _localStorage = localStorage ?? EducationLocalStorage();

  final ApiClient apiClient;
  final EducationLocalStorage _localStorage;

  Future<EducationCategory> loadSavedCategory() =>
      _localStorage.loadLastCategory();

  Future<void> saveSelectedCategory(EducationCategory category) =>
      _localStorage.saveLastCategory(category);

  Future<String> loadSavedQuery() => _localStorage.loadLastQuery();

  Future<void> saveSearchQuery(String query) =>
      _localStorage.saveLastQuery(query);

  Future<EducationLoadResult> loadCachedOrSeed() async {
    final cached = await _localStorage.getCachedArticles();
    final lastSync = await _localStorage.loadLastSync();

    if (cached.isNotEmpty) {
      return EducationLoadResult(
        articles: cached,
        source: EducationDataSource.localCache,
        lastSync: lastSync,
      );
    }

    return EducationLoadResult(
      articles: educationArticles,
      source: EducationDataSource.seed,
      lastSync: lastSync,
    );
  }

  Future<EducationLoadResult> fetchFromApi() async {
    try {
      final response = await apiClient.dio.get<Map<String, dynamic>>(
        '/edukasi',
      );
      final body = response.data;
      final rawList = body?['data'];

      if (rawList is List) {
        final parsed = rawList
            .whereType<Map>()
            .map(
              (item) => EducationArticle.fromJson(
                Map<String, dynamic>.from(item),
              ),
            )
            .where((item) => item.title.trim().isNotEmpty)
            .toList();

        if (parsed.isNotEmpty) {
          final now = DateTime.now();
          await _localStorage.cacheArticles(parsed);
          await _localStorage.saveLastSync(now);
          return EducationLoadResult(
            articles: parsed,
            source: EducationDataSource.api,
            lastSync: now,
          );
        }
      }

      final fallback = await loadCachedOrSeed();
      return EducationLoadResult(
        articles: fallback.articles,
        source: fallback.source,
        lastSync: fallback.lastSync,
        errorMessage: 'Menampilkan data tersimpan (offline)',
      );
    } catch (_) {
      final fallback = await loadCachedOrSeed();
      return EducationLoadResult(
        articles: fallback.articles,
        source: fallback.source,
        lastSync: fallback.lastSync,
        errorMessage: 'Menampilkan data tersimpan (offline)',
      );
    }
  }
}
