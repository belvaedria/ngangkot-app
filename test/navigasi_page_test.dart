import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile_ngangkot/core/network/api_client.dart';
import 'package:mobile_ngangkot/features/auth/data/auth_local_storage.dart';
import 'package:mobile_ngangkot/features/auth/data/auth_repository.dart';
import 'package:mobile_ngangkot/features/auth/data/models/auth_user.dart';
import 'package:mobile_ngangkot/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:mobile_ngangkot/features/routes/data/models/navigation_account.dart';
import 'package:mobile_ngangkot/features/routes/presentation/bloc/saved_places_cubit.dart';
import 'package:mobile_ngangkot/features/routes/presentation/pages/search_history_page.dart';
import 'package:mobile_ngangkot/features/routes/presentation/widgets/add_place_sheet.dart';
import 'package:mobile_ngangkot/features/routes/presentation/widgets/saved_places_panel.dart';
import 'package:mobile_ngangkot/features/routes/data/models/navigasi_request.dart';
import 'package:mobile_ngangkot/features/routes/data/models/navigasi_response.dart';
import 'package:mobile_ngangkot/features/routes/data/models/navigasi_segment.dart';
import 'package:mobile_ngangkot/features/routes/data/models/place_prediction.dart';
import 'package:mobile_ngangkot/features/routes/data/repositories/navigasi_repository.dart';
import 'package:mobile_ngangkot/features/routes/data/repositories/places_repository.dart';
import 'package:mobile_ngangkot/features/routes/presentation/bloc/navigasi_bloc.dart';
import 'package:mobile_ngangkot/features/routes/presentation/pages/navigasi_page.dart';

class _FakePlacesRepository extends PlacesRepository {
  _FakePlacesRepository() : super(apiClient: ApiClient());

  final List<String> queries = [];

  @override
  Future<List<PlacePrediction>> autocomplete(
    String query, {
    CancelToken? cancelToken,
  }) async {
    queries.add(query);
    return [
      PlacePrediction(
        placeId: 'place_stasiun',
        mainText: 'Stasiun Bandung',
        secondaryText: 'Jl. Kebon Kawung, Cicendo, Kota Bandung',
        description: 'Stasiun Bandung, Jl. Kebon Kawung, Cicendo, Kota Bandung',
      ),
      PlacePrediction(
        placeId: 'place_braga',
        mainText: 'Braga City Walk',
        secondaryText: 'Jl. Braga No. 99-101, Sumur Bandung',
        description: 'Braga City Walk, Jl. Braga No. 99-101, Sumur Bandung',
      ),
    ];
  }

  @override
  Future<PlaceDetails> getPlaceDetails(String placeId) async {
    if (placeId == 'place_braga') {
      return const PlaceDetails(
        name: 'Braga City Walk',
        formattedAddress: 'Jl. Braga No. 99-101, Sumur Bandung',
        lat: -6.9178,
        lng: 107.6095,
      );
    }
    return const PlaceDetails(
      name: 'Stasiun Bandung',
      formattedAddress: 'Jl. Kebon Kawung, Cicendo, Kota Bandung',
      lat: -6.9126,
      lng: 107.6024,
    );
  }
}

class _FakeNavigasiRepository extends NavigasiRepository {
  _FakeNavigasiRepository()
    : super(apiClient: ApiClient(), currentToken: () => 'token');

  @override
  Future<SavedPlace> savePlace(String token, PlaceSelection place) async =>
      SavedPlace(1, place);

  @override
  Future<void> deletePlace(String token, int id) async {
    expect(id, 1);
  }

  @override
  Future<SearchPage> history({int? before}) async => (
    entries: [
      SearchEntry(
        const NavigasiRequest(
          namaAsal: 'Rumah',
          namaTujuan: 'Kantor',
          latAsal: -6.92,
          lngAsal: 107.61,
          latTujuan: -6.95,
          lngTujuan: 107.63,
        ),
        DateTime(2026, 12, 10, 7, 30),
      ),
    ],
    nextBefore: null,
  );

  NavigasiRequest? lastRequest;

  @override
  Future<NavigasiResponse> cariRute(NavigasiRequest request) async {
    lastRequest = request;
    return NavigasiResponse(
      success: true,
      message: 'Rute berhasil ditemukan.',
      asal: NavigasiLocation(
        nama: request.namaAsal ?? 'Lokasi Anda',
        lat: request.latAsal,
        lng: request.lngAsal,
      ),
      tujuan: NavigasiLocation(
        nama: request.namaTujuan ?? 'Tujuan',
        lat: request.latTujuan,
        lng: request.lngTujuan,
      ),
      routes: const [
        NavigasiRoute(
          ok: true,
          variant: 'min_time',
          signature: '1|3',
          totalDistanceM: 4200,
          totalDurationMin: 18,
          totalFare: 5000,
          totalFareLabel: 'Rp 5.000',
          segments: [
            NavigasiSegment(
              type: 'walk',
              from: NavigasiPoint(
                lat: -6.9178,
                lng: 107.6095,
                name: 'Jl. Braga',
              ),
              to: NavigasiPoint(
                lat: -6.9165,
                lng: 107.6080,
                name: 'Jl. Suniaraja',
              ),
              distanceM: 250,
              durationMin: 4,
              instruction: 'Jalan kaki',
            ),
            NavigasiSegment(
              type: 'angkot',
              trayekId: 3,
              trayekName: 'Sarijadi - Stasiun Hall',
              trayekColor: '#1abc9c',
              from: NavigasiPoint(
                lat: -6.9165,
                lng: 107.6080,
                name: 'Jl. Suniaraja',
              ),
              to: NavigasiPoint(
                lat: -6.9126,
                lng: 107.6024,
                name: 'Stasiun Bandung',
              ),
              distanceM: 3950,
              durationMin: 14,
              fare: 5000,
              fareLabel: 'Rp 5.000',
              instruction: 'Naik Sarijadi - Stasiun Hall',
            ),
          ],
          mapGeojson: {},
        ),
      ],
    );
  }
}

void main() {
  test('PlacePrediction dan PlaceDetails mem-parsing JSON dengan benar', () {
    final prediction = PlacePrediction.fromJson({
      'place_id': 'abc123',
      'structured_formatting': {
        'main_text': 'Gedung Sate',
        'secondary_text': 'Jl. Diponegoro No. 22, Bandung',
      },
      'description': 'Gedung Sate, Jl. Diponegoro No. 22, Bandung',
    });

    expect(prediction.placeId, 'abc123');
    expect(prediction.mainText, 'Gedung Sate');
    expect(prediction.secondaryText, 'Jl. Diponegoro No. 22, Bandung');

    final details = PlaceDetails.fromJson({
      'name': 'Gedung Sate',
      'formatted_address': 'Jl. Diponegoro No. 22, Bandung',
      'geometry': {
        'location': {'lat': -6.9025, 'lng': 107.6188},
      },
    });

    expect(details.lat, -6.9025);
    expect(details.lng, 107.6188);
    expect(details.displayLabel, 'Gedung Sate');
  });

  testWidgets(
    'NavigasiPage menampilkan Lokasi Anda default, dropdown hanya saat mengetik, dan panel hasil saat lengkap',
    (tester) async {
      final placesRepo = _FakePlacesRepository();
      final navigasiRepo = _FakeNavigasiRepository();
      final bloc = NavigasiBloc(repository: navigasiRepo);
      addTearDown(bloc.close);

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider.value(
            value: bloc,
            child: NavigasiPage(onBack: () {}, placesRepository: placesRepo),
          ),
        ),
      );
      await tester.pump();

      // Default origin adalah "Lokasi Anda".
      expect(find.text('Lokasi Anda'), findsOneWidget);
      expect(find.text('Mau ke mana hari ini?'), findsOneWidget);

      // Klik field Tujuan tanpa mengetik -> dropdown TIDAK boleh muncul.
      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(2));
      await tester.tap(fields.at(1));
      await tester.pump();
      expect(placesRepo.queries, isEmpty);

      // Ketik manual di field Lokasi awal -> dropdown muncul.
      await tester.tap(fields.at(0));
      await tester.pump();
      await tester.enterText(fields.at(0), 'Braga');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 550));
      await tester.pump();

      expect(find.text('Braga City Walk'), findsWidgets);
      expect(find.text('Pilih di peta'), findsOneWidget);
      expect(find.text('Mau ke mana hari ini?'), findsNothing);

      // Pilih Braga City Walk sebagai lokasi awal -> dropdown tertutup.
      final bragaItem = find.text('Braga City Walk').first;
      await tester.ensureVisible(bragaItem);
      await tester.tap(bragaItem);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Pilih di peta'), findsNothing);

      // Ketik manual di field Tujuan -> dropdown muncul juga untuk Tujuan.
      await tester.tap(fields.at(1));
      await tester.pump();
      await tester.enterText(fields.at(1), 'Stasiun');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 550));
      await tester.pump();

      expect(
        find.text('Jl. Kebon Kawung, Cicendo, Kota Bandung'),
        findsOneWidget,
      );

      // Pilih Stasiun Bandung -> kedua field lengkap -> muncul panel hasil draggable.
      final stasiunItem = find.text('Stasiun Bandung').first;
      await tester.ensureVisible(stasiunItem);
      await tester.tap(stasiunItem);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(navigasiRepo.lastRequest, isNotNull);
      expect(navigasiRepo.lastRequest!.namaAsal, 'Braga City Walk');
      expect(navigasiRepo.lastRequest!.namaTujuan, 'Stasiun Bandung');
      expect(find.text('PILIHAN PERJALANAN'), findsOneWidget);
      expect(find.byTooltip('simpan lokasi'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^\d+ rute$')), findsNothing);
      expect(find.text('18 menit'), findsOneWidget);
      expect(find.text('Rp 5.000'), findsWidgets);
      expect(find.text('Sarijadi - Stasiun Hall'), findsWidgets);

      await tester.tap(find.byTooltip('simpan lokasi'));
      await tester.pumpAndSettle();
      expect(find.text('Login Diperlukan'), findsOneWidget);
      await tester.tap(find.text('Nanti'));
      await tester.pumpAndSettle();
      expect(find.text('PILIHAN PERJALANAN'), findsOneWidget);
    },
  );

  testWidgets('NavigasiPage mendukung mode pilih peta dengan tombol batal', (
    tester,
  ) async {
    final placesRepo = _FakePlacesRepository();
    final navigasiRepo = _FakeNavigasiRepository();
    final bloc = NavigasiBloc(repository: navigasiRepo);
    addTearDown(bloc.close);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: bloc,
          child: NavigasiPage(onBack: () {}, placesRepository: placesRepo),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byType(TextField).first);
    await tester.pump();
    await tester.tap(find.text('Pilih di peta'));
    await tester.pump();
    expect(
      find.text('Ketuk peta untuk menentukan Lokasi Awal'),
      findsOneWidget,
    );

    await tester.tap(find.text('Batal'));
    await tester.pump();
    expect(find.text('Ketuk peta untuk menentukan Lokasi Awal'), findsNothing);
  });

  testWidgets(
    'Tambah memfokuskan alamat, mengisi nama, dan membatalkan pilihan saat alamat berubah',
    (tester) async {
      final saved = SavedPlacesCubit(_FakeNavigasiRepository());
      addTearDown(saved.close);
      final places = _FakePlacesRepository();
      await tester.pumpWidget(
        BlocProvider.value(
          value: saved,
          child: MaterialApp(
            theme: ThemeData.dark(),
            home: Scaffold(
              body: Builder(
                builder: (context) => FilledButton(
                  onPressed: () => showModalBottomSheet<bool>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => AddPlaceSheet(places: places),
                  ),
                  child: const Text('Tambah'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Tambah'));
      await tester.pumpAndSettle();
      final name = find.byType(TextField).first;
      final address = find.byType(TextField).last;
      expect(tester.widget<TextField>(address).focusNode!.hasFocus, isTrue);
      expect(tester.widget<TextField>(name).enabled, isFalse);
      expect(tester.widget<TextField>(address).controller!.text, isEmpty);
      expect(places.queries, isEmpty);
      expect(find.text('Ketik minimal 3 karakter.'), findsOneWidget);
      expect(find.text('Gedung Sate'), findsNothing);
      await tester.enterText(address, 'Sta');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(places.queries, ['Sta']);
      await tester.tap(find.text('Stasiun Bandung'));
      await tester.pump();
      expect(tester.widget<TextField>(name).enabled, isTrue);
      expect(
        tester.widget<TextField>(address).controller!.text,
        'Stasiun Bandung, Jl. Kebon Kawung, Cicendo, Kota Bandung',
      );
      expect(find.text('Memuat detail lokasi…'), findsNothing);
      expect(
        tester.widget<TextField>(name).controller!.text,
        'Stasiun Bandung',
      );
      await tester.enterText(address, 'Braga');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(name).enabled, isFalse);
      await tester.tap(find.text('Braga City Walk'));
      await tester.pumpAndSettle();
      await tester.enterText(name, 'Kantor');
      await tester.pump();
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      final result = saved.state.places.single.place;
      expect(result.name, 'Kantor');
      expect(result.formattedAddress, contains('Jl. Braga'));
      expect(result, isA<PlaceById>());
      expect(result.placeId, 'place_braga');
    },
  );

  testWidgets(
    'Membuka ulang riwayat memakai kedua titik dan dapat menyimpan tujuan',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final auth = AuthCubit(
        repository: AuthRepository(apiClient: ApiClient()),
      );
      addTearDown(auth.close);
      await AuthLocalStorage().saveSession(
        'token',
        const AuthUser(
          id: 1,
          name: 'Tes',
          email: 'tes@example.org',
          role: 'passenger',
        ),
      );
      await auth.restoreSession();
      final repo = _FakeNavigasiRepository();
      final saved = SavedPlacesCubit(repo);
      addTearDown(saved.close);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            RepositoryProvider<PlacesRepository>.value(
              value: PlacesRepository(apiClient: repo.apiClient),
            ),
            BlocProvider.value(value: auth),
            BlocProvider.value(value: saved),
            BlocProvider(create: (_) => NavigasiBloc(repository: repo)),
          ],
          child: const MaterialApp(home: SearchHistoryPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Rumah'), findsOneWidget);
      await tester.tap(find.text('Kantor'));
      await tester.pumpAndSettle();
      expect(repo.lastRequest!.latAsal, -6.92);
      expect(repo.lastRequest!.lngTujuan, 107.63);
      expect(find.text('Rute ke Kantor'), findsOneWidget);
      await tester.tap(find.byTooltip('simpan lokasi'));
      await tester.pumpAndSettle();
      expect(saved.state.places.single.place.name, 'Kantor');
      expect(find.byIcon(Icons.bookmark_rounded), findsOneWidget);
    },
  );

  testWidgets(
    'Daftar lokasi dapat dipilih dan dihapus dengan konfirmasi di layar kecil',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final saved = SavedPlacesCubit(_FakeNavigasiRepository());
      addTearDown(saved.close);
      const place = PlaceDetails(
        name: 'Rumah',
        formattedAddress: 'Jl. Braga',
        lat: -6.92,
        lng: 107.61,
      );
      await saved.save(place);
      PlaceSelection? picked;
      await tester.pumpWidget(
        BlocProvider.value(
          value: saved,
          child: MaterialApp(
            home: Scaffold(
              body: SavedPlacesPanel(onSelect: (value) => picked = value),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Rumah'));
      expect(picked, place);
      await tester.tap(find.byTooltip('Hapus Rumah'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada lokasi tersimpan.'), findsOneWidget);
    },
  );
}
