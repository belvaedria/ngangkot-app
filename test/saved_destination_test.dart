import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile_ngangkot/app/app_shell.dart';
import 'package:mobile_ngangkot/core/network/api_client.dart';
import 'package:mobile_ngangkot/features/auth/data/auth_repository.dart';
import 'package:mobile_ngangkot/features/auth/data/models/auth_user.dart';
import 'package:mobile_ngangkot/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:mobile_ngangkot/features/auth/presentation/cubit/auth_state.dart';
import 'package:mobile_ngangkot/features/routes/data/models/navigation_account.dart';
import 'package:mobile_ngangkot/features/routes/data/models/place_prediction.dart';
import 'package:mobile_ngangkot/features/routes/data/repositories/navigasi_repository.dart';
import 'package:mobile_ngangkot/features/routes/data/repositories/places_repository.dart';
import 'package:mobile_ngangkot/features/routes/presentation/bloc/navigasi_bloc.dart';
import 'package:mobile_ngangkot/features/routes/presentation/bloc/saved_places_cubit.dart';
import 'package:mobile_ngangkot/features/routes/presentation/widgets/navigasi_search_card.dart';
import 'package:mobile_ngangkot/features/routes/presentation/widgets/saved_places_panel.dart';

const _saved = PlaceById(
  name: 'Rumah <3',
  formattedAddress: 'Jl. Merdeka, Bandung',
  placeId: 'saved-address',
);

Future<void> _openOffline(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final client = ApiClient();
  client.dio.close(force: true);
  final repo = NavigasiRepository(apiClient: client);
  final auth = AuthCubit(repository: AuthRepository(apiClient: client));
  auth.emit(
    const AuthState(
      token: 'session',
      user: AuthUser(
        id: 1,
        name: 'Tes',
        email: 'tes@example.org',
        role: 'passenger',
      ),
    ),
  );
  final saved = SavedPlacesCubit(repo);
  saved.emit(const SavedPlacesState(places: [SavedPlace(1, _saved)]));
  addTearDown(saved.close);
  addTearDown(auth.close);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        RepositoryProvider(create: (_) => PlacesRepository(apiClient: client)),
        BlocProvider.value(value: auth),
        BlocProvider.value(value: saved),
        BlocProvider(create: (_) => NavigasiBloc(repository: repo)),
      ],
      child: MaterialApp(
        home: AppShell(
          homePageBuilder: (actions) => Column(
            children: [
              IconButton(
                onPressed: actions.openMenu,
                icon: const Icon(Icons.menu),
              ),
              TextButton(
                onPressed: actions.openJourney,
                child: const Text('Navigasi'),
              ),
            ],
          ),
          profilePage: const SizedBox(),
          themeMode: ThemeMode.light,
          onThemeChanged: (_) {},
        ),
      ),
    ),
  );
}

NavigasiSearchCard _card(WidgetTester tester) =>
    tester.widget<NavigasiSearchCard>(
      find.byType(NavigasiSearchCard, skipOffstage: false),
    );

void main() {
  testWidgets('Drawer langsung mengisi Tujuan meskipun detail tidak tersedia', (
    tester,
  ) async {
    await _openOffline(tester);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lokasi tersimpan'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.text(_saved.name));
    await tester.pump();
    expect(_card(tester).destinationController.text, _saved.name);
    await tester.pump(const Duration(milliseconds: 400));
    expect(_card(tester).destinationController.text, _saved.name);
    expect(_card(tester).originController.text, 'Lokasi Anda');
    expect(
      find.text('Koordinat belum tersedia. Coba lagi nanti.'),
      findsNothing,
    );
    await tester.tap(find.text('Coba lagi'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(_card(tester).destinationController.text, _saved.name);
    await tester.tap(find.text('Pilih di peta'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Ketuk peta untuk menentukan Tujuan'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(_card(tester).destinationController.text, _saved.name);
    ScaffoldMessenger.of(tester.element(find.byType(NavigasiSearchCard)))
        .showSnackBar(const SnackBar(content: Text('GPS tidak tersedia')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Pilih di peta'));
    await tester.pump();
    expect(find.text('GPS tidak tersedia'), findsNothing);
    await tester.tap(find.text('Konfirmasi titik lokasi'));
    await tester.pump();
    expect(_card(tester).destinationController.text, _saved.name);
    expect(find.text('Coba lagi'), findsNothing);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Hapus ${_saved.name}'), findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets(
    'Panel Navigasi mengisi Tujuan tanpa mengganti asal yang diketik',
    (tester) async {
      await _openOffline(tester);
      await tester.tap(find.text('Navigasi'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final saved = find.text(_saved.name);
      final popular = find.text('Braga City Walk');
      expect(tester.getTopLeft(saved).dx, tester.getTopLeft(popular).dx);
      expect(
        tester.widget<Text>(saved).style,
        tester.widget<Text>(popular).style,
      );
      expect(
        tester.widget<Text>(find.text(_saved.formattedAddress)).maxLines,
        1,
      );
      expect(find.text('Tambah'), findsOneWidget);
      expect(find.byTooltip('Hapus ${_saved.name}'), findsNothing);
      final fields = find.byType(TextField);
      await tester.enterText(fields.first, 'A');
      _card(tester).originFocusNode.unfocus();
      await tester.pump(const Duration(milliseconds: 400));
      final item = find.descendant(
        of: find.byType(SavedPlacesPanel),
        matching: find.text(_saved.name),
      );
      await tester.ensureVisible(item);
      await tester.tap(item);
      await tester.pump();
      expect(_card(tester).destinationController.text, _saved.name);
      expect(_card(tester).originController.text, 'A');
      await tester.enterText(fields.last, 'B');
      _card(tester).destinationFocusNode.unfocus();
      await tester.pump(const Duration(milliseconds: 400));
      expect(_card(tester).destinationController.text, 'B');
      expect(find.text('Coba lagi'), findsNothing);
    },
  );
}
