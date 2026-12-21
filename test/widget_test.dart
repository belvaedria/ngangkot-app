// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_ngangkot/features/routes/data/models/place_prediction.dart';
import 'package:mobile_ngangkot/features/routes/data/repositories/navigasi_repository.dart';
import 'package:mobile_ngangkot/features/routes/presentation/bloc/saved_places_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile_ngangkot/core/network/api_client.dart';
import 'package:mobile_ngangkot/features/routes/data/repositories/places_repository.dart';
import 'package:mobile_ngangkot/features/routes/presentation/widgets/add_place_sheet.dart';
import 'package:mobile_ngangkot/features/routes/presentation/widgets/places_dropdown.dart';
import 'package:mobile_ngangkot/main.dart';

void main() {
  testWidgets('Ngangkot app displays its home screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const NgangkotApp());

    expect(find.text('Mau ke mana hari ini?'), findsOneWidget);
  });

  testWidgets('Drawer, Profil dan riwayat menampilkan dialog login yang sama', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const NgangkotApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Rute favorit'), findsNothing);
    await tester.tap(find.text('Lokasi tersimpan'));
    await tester.pumpAndSettle();
    expect(find.text('Login Diperlukan'), findsOneWidget);
    await tester.tap(find.text('Nanti'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk atau daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Login Diperlukan'), findsOneWidget);
    await tester.tap(find.text('Masuk / Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk Akun'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Riwayat perjalanan'));
    await tester.pumpAndSettle();
    expect(find.text('Login Diperlukan'), findsOneWidget);
    await tester.tap(find.text('Nanti'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk atau daftar'), findsOneWidget);
  });

  testWidgets(
    'Panel tambah siap mengetik dan tidak menampilkan lokasi statis',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 740);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AddPlaceSheet(
              places: PlacesRepository(apiClient: ApiClient()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      expect(tester.widget<TextField>(fields.first).enabled, isFalse);
      expect(tester.widget<TextField>(fields.last).focusNode!.hasFocus, isTrue);
      expect(tester.widget<TextField>(fields.last).controller!.text, isEmpty);
      expect(find.byType(PlacesDropdown), findsOneWidget);
      expect(find.text('Gedung Sate'), findsNothing);
      await tester.enterText(fields.last, 'Stasiun');
      await tester.pump();
      expect(
        tester.widget<PlacesDropdown>(find.byType(PlacesDropdown)).query,
        'Stasiun',
      );
      await tester.enterText(fields.last, 'St');
      await tester.pump();
      await tester.pump(PlacesRepository.searchDelay);
      expect(find.text('Ketik minimal 3 karakter.'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.bySubtype<FilledButton>()).onPressed,
        isNull,
      );
    },
  );

  testWidgets('Memilih satu alamat langsung mengisi nama dan alamat lengkap', (
    tester,
  ) async {
    final client = ApiClient();
    final saved = SavedPlacesCubit(NavigasiRepository(apiClient: client));
    addTearDown(saved.close);
    final requests = <String>[];
    client.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          requests.add(request.path);
          handler.next(request);
        },
      ),
    );
    await tester.pumpWidget(
      BlocProvider.value(
        value: saved,
        child: MaterialApp(
          home: Scaffold(
            body: AddPlaceSheet(places: PlacesRepository(apiClient: client)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    const title = 'Jalan Gunung Satria No.7';
    const fullAddress =
        '$title, Pasirkaliki, Kota Cimahi, Jawa Barat, Indonesia';
    final result = PlacePrediction.fromJson({
      'place_id': 'selected-id',
      'name': title,
      'address': fullAddress,
    });
    tester.widget<PlacesDropdown>(find.byType(PlacesDropdown)).onSelect(result);
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    expect(find.byType(PlacesDropdown), findsNothing);
    expect(tester.widget<TextField>(fields.first).controller!.text, title);
    expect(tester.widget<TextField>(fields.last).controller!.text, fullAddress);
    expect(tester.widget<TextField>(fields.first).enabled, isTrue);
    expect(
      tester.widget<FilledButton>(find.bySubtype<FilledButton>()).onPressed,
      isNotNull,
    );
    await tester.enterText(fields.first, 'Rumah');
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(fields.last).controller!.text, fullAddress);
    expect(requests, isEmpty);
    await tester.tap(find.byTooltip('Hapus alamat'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(fields.first).enabled, isFalse);
    expect(tester.widget<TextField>(fields.first).controller!.text, isEmpty);
    expect(find.byType(PlacesDropdown), findsOneWidget);
  });
}
