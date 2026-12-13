import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile_ngangkot/core/network/api_client.dart';
import 'package:mobile_ngangkot/features/education/data/education_local_storage.dart';
import 'package:mobile_ngangkot/features/education/data/education_repository.dart';
import 'package:mobile_ngangkot/features/education/data/models/education_article.dart';
import 'package:mobile_ngangkot/features/education/presentation/cubit/education_cubit.dart';
import 'package:mobile_ngangkot/features/education/presentation/pages/education_page.dart';

class _FakeEducationRepository extends EducationRepository {
  _FakeEducationRepository({
    required this.apiArticles,
    super.localStorage,
  }) : super(apiClient: ApiClient());

  final List<EducationArticle> apiArticles;

  @override
  Future<EducationLoadResult> fetchFromApi() async {
    return EducationLoadResult(
      articles: apiArticles,
      source: EducationDataSource.api,
      lastSync: DateTime(2026, 12, 13, 18, 0),
    );
  }
}

const _sampleArticles = <EducationArticle>[
  EducationArticle(
    id: 'artikel-1',
    title: 'Tips Naik Angkot untuk Pemula',
    content: 'Perhatikan kode trayek dan siapkan uang pas Rp3.000.',
    category: EducationCategory.tips,
  ),
  EducationArticle(
    id: 'artikel-2',
    title: 'Panduan Sistem Pembayaran Estafet',
    content: 'Serahkan ongkos estafet ke penumpang depan saat akan turun.',
    category: EducationCategory.panduan,
  ),
  EducationArticle(
    id: 'faq-1',
    title: 'Bagaimana cara bayar estafet di angkot?',
    content: 'Uang diteruskan lewat penumpang di depan menuju pengemudi.',
    category: EducationCategory.faq,
    targetLabel: 'Penumpang',
  ),
];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('EducationLocalStorage menyimpan tema, kategori, query, dan cache', () async {
    await EducationLocalStorage.persistThemeMode(ThemeMode.dark);
    final loadedTheme = await EducationLocalStorage.loadInitialThemeMode();
    expect(loadedTheme, ThemeMode.dark);

    final storage = EducationLocalStorage();
    await storage.saveLastCategory(EducationCategory.panduan);
    await storage.saveLastQuery('estafet');
    await storage.cacheArticles(_sampleArticles);

    expect(await storage.loadLastCategory(), EducationCategory.panduan);
    expect(await storage.loadLastQuery(), 'estafet');

    final cached = await storage.getCachedArticles();
    expect(cached.length, 3);
    expect(cached.first.title, 'Tips Naik Angkot untuk Pemula');
  });

  test('EducationCubit memulihkan preferensi dan memfilter materi', () async {
    SharedPreferences.setMockInitialValues({
      EducationLocalStorage.lastCategoryKey: 'tips',
      EducationLocalStorage.lastQueryKey: '',
    });

    final repo = _FakeEducationRepository(
      apiArticles: _sampleArticles,
      localStorage: EducationLocalStorage(),
    );
    final cubit = EducationCubit(repository: repo);

    await cubit.initialize();
    expect(cubit.state.selectedCategory, EducationCategory.tips);
    expect(cubit.state.filteredArticles.length, 1);

    await cubit.updateQuery('estafet');
    expect(cubit.state.selectedCategory, EducationCategory.panduan);
    expect(cubit.state.filteredArticles.first.id, 'artikel-2');

    cubit.toggleFaq('faq-1');
    expect(cubit.state.expandedFaqIds.contains('faq-1'), isTrue);
    await cubit.close();
  });

  testWidgets('EducationPage tampil rapi di Light/Dark Mode dan Accordion FAQ bekerja', (
    WidgetTester tester,
  ) async {
    final repo = _FakeEducationRepository(
      apiArticles: _sampleArticles,
      localStorage: EducationLocalStorage(),
    );
    final cubit = EducationCubit(repository: repo);

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          theme: ThemeData.light(useMaterial3: true),
          darkTheme: ThemeData.dark(useMaterial3: true),
          themeMode: ThemeMode.dark,
          home: Scaffold(
            body: EducationPage(onBack: () {}),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Pusat Edukasi Ngangkot'), findsOneWidget);
    expect(find.text('Tips'), findsOneWidget);
    expect(find.text('Panduan'), findsOneWidget);
    expect(find.text('FAQ'), findsOneWidget);
    expect(find.text('Tips Naik Angkot untuk Pemula'), findsOneWidget);

    await tester.ensureVisible(find.text('FAQ'));
    await tester.tap(find.text('FAQ'));
    await tester.pumpAndSettle();

    expect(find.text('Bagaimana cara bayar estafet di angkot?'), findsOneWidget);
    expect(
      find.text('Uang diteruskan lewat penumpang di depan menuju pengemudi.'),
      findsNothing,
    );

    await tester.ensureVisible(
      find.text('Bagaimana cara bayar estafet di angkot?'),
    );
    await tester.tap(find.text('Bagaimana cara bayar estafet di angkot?'));
    await tester.pumpAndSettle();

    expect(
      find.text('Uang diteruskan lewat penumpang di depan menuju pengemudi.'),
      findsOneWidget,
    );
  });
}
