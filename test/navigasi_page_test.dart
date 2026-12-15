import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_ngangkot/core/network/api_client.dart';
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
  _FakeNavigasiRepository() : super(apiClient: ApiClient());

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
            child: NavigasiPage(
              onBack: () {},
              placesRepository: placesRepo,
            ),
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
      expect(find.text('Pilih langsung di peta'), findsNothing);

      // Ketik manual di field Lokasi awal -> dropdown muncul.
      await tester.tap(fields.at(0));
      await tester.pump();
      await tester.enterText(fields.at(0), 'Braga');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      expect(find.text('Braga City Walk'), findsWidgets);
      expect(find.text('Pilih langsung di peta'), findsOneWidget);
      expect(find.text('Mau ke mana hari ini?'), findsNothing);

      // Pilih Braga City Walk sebagai lokasi awal -> dropdown tertutup.
      final bragaItem = find.text('Braga City Walk').first;
      await tester.ensureVisible(bragaItem);
      await tester.tap(bragaItem);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Pilih langsung di peta'), findsNothing);

      // Ketik manual di field Tujuan -> dropdown muncul juga untuk Tujuan.
      await tester.tap(fields.at(1));
      await tester.pump();
      await tester.enterText(fields.at(1), 'Stasiun');
      await tester.pump(const Duration(milliseconds: 400));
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
      expect(find.text('18 menit'), findsOneWidget);
      expect(find.text('Rp 5.000'), findsWidgets);
      expect(find.text('Sarijadi - Stasiun Hall'), findsWidgets);
    },
  );

  testWidgets(
    'NavigasiPage mendukung mode pilih peta dengan tombol batal',
    (tester) async {
      final placesRepo = _FakePlacesRepository();
      final navigasiRepo = _FakeNavigasiRepository();
      final bloc = NavigasiBloc(repository: navigasiRepo);
      addTearDown(bloc.close);

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider.value(
            value: bloc,
            child: NavigasiPage(
              onBack: () {},
              placesRepository: placesRepo,
            ),
          ),
        ),
      );
      await tester.pump();

      final mapButtons = find.byTooltip('Pilih lokasi di peta');
      expect(mapButtons, findsNWidgets(2));

      await tester.tap(mapButtons.first);
      await tester.pump();
      expect(find.text('Ketuk peta untuk menentukan Lokasi Awal'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pump();
      expect(find.text('Ketuk peta untuk menentukan Lokasi Awal'), findsNothing);
    },
  );
}
