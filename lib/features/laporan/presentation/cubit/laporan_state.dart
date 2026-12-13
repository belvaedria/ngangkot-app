import '../../data/models/laporan_item.dart';

enum LaporanTab { saya, publik }

class LaporanState {
  const LaporanState({
    this.activeTab = LaporanTab.saya,
    this.ownReports = const [],
    this.summary = const LaporanSummary(),
    this.publicCategories = const [],
    this.publicReports = const [],
    this.selectedOwnCategory,
    this.selectedPublicCategory,
    this.isLoading = false,
    this.isRefreshing = false,
    this.isSubmitting = false,
    this.fromApi = false,
    this.statusNote,
    this.errorMessage,
    this.initialized = false,
  });

  final LaporanTab activeTab;
  final List<LaporanItem> ownReports;
  final LaporanSummary summary;
  final List<LaporanCategoryInfo> publicCategories;
  final List<LaporanItem> publicReports;
  final String? selectedOwnCategory;
  final String? selectedPublicCategory;
  final bool isLoading;
  final bool isRefreshing;
  final bool isSubmitting;
  final bool fromApi;
  final String? statusNote;
  final String? errorMessage;
  final bool initialized;

  List<LaporanItem> get filteredOwnReports {
    final filter = selectedOwnCategory;
    if (filter == null) return ownReports;
    if (filter == 'belum') {
      return ownReports
          .where((item) => (item.kategoriKeluhan ?? '').isEmpty)
          .toList();
    }
    return ownReports.where((item) => item.kategoriKeluhan == filter).toList();
  }

  List<LaporanItem> get filteredPublicReports {
    final filter = selectedPublicCategory;
    if (filter == null) return const [];
    return publicReports
        .where((item) => item.kategoriKeluhan == filter)
        .toList();
  }

  LaporanState copyWith({
    LaporanTab? activeTab,
    List<LaporanItem>? ownReports,
    LaporanSummary? summary,
    List<LaporanCategoryInfo>? publicCategories,
    List<LaporanItem>? publicReports,
    String? selectedOwnCategory,
    bool clearSelectedOwnCategory = false,
    String? selectedPublicCategory,
    bool clearSelectedPublicCategory = false,
    bool? isLoading,
    bool? isRefreshing,
    bool? isSubmitting,
    bool? fromApi,
    String? statusNote,
    bool clearStatusNote = false,
    String? errorMessage,
    bool clearErrorMessage = false,
    bool? initialized,
  }) {
    return LaporanState(
      activeTab: activeTab ?? this.activeTab,
      ownReports: ownReports ?? this.ownReports,
      summary: summary ?? this.summary,
      publicCategories: publicCategories ?? this.publicCategories,
      publicReports: publicReports ?? this.publicReports,
      selectedOwnCategory: clearSelectedOwnCategory
          ? null
          : (selectedOwnCategory ?? this.selectedOwnCategory),
      selectedPublicCategory: clearSelectedPublicCategory
          ? null
          : (selectedPublicCategory ?? this.selectedPublicCategory),
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      fromApi: fromApi ?? this.fromApi,
      statusNote: clearStatusNote ? null : (statusNote ?? this.statusNote),
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      initialized: initialized ?? this.initialized,
    );
  }
}
