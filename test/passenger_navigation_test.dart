import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_ngangkot/app/app_menu_button.dart';
import 'package:mobile_ngangkot/features/auth/data/models/auth_user.dart';
import 'package:mobile_ngangkot/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:mobile_ngangkot/features/auth/presentation/cubit/auth_state.dart';
import 'package:mobile_ngangkot/features/education/presentation/pages/education_page.dart';
import 'package:mobile_ngangkot/features/laporan/presentation/pages/laporan_page.dart';
import 'package:mobile_ngangkot/features/routes/data/models/trayek_model.dart';
import 'package:mobile_ngangkot/features/routes/presentation/bloc/trayek_bloc.dart';
import 'package:mobile_ngangkot/features/routes/presentation/bloc/trayek_state.dart';
import 'package:mobile_ngangkot/features/routes/presentation/pages/navigasi_page.dart';
import 'package:mobile_ngangkot/features/routes/presentation/pages/trayek_detail_page.dart';
import 'package:mobile_ngangkot/features/routes/presentation/pages/trayek_page.dart';
import 'package:mobile_ngangkot/features/routes/presentation/widgets/trayek_list_view.dart';
import 'package:mobile_ngangkot/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _start(
  WidgetTester tester, {
  ThemeMode mode = ThemeMode.light,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  tester.view.padding = const FakeViewPadding(top: 42, bottom: 24);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetPadding);
  await tester.pumpWidget(NgangkotApp(initialThemeMode: mode));
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester, String label) async {
  final button = find.text(label);
  await tester.ensureVisible(button);
  await tester.tap(button);
  // Allow the route to animate in without waiting on GPS or HTTP.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump();
}

Future<void> _systemBack(WidgetTester tester) async {
  expect(await tester.binding.handlePopRoute(), isTrue);
  await tester.pumpAndSettle();
}

void main() {
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('Menu Beranda dan Profil sejajar di bawah status bar ($mode)', (
      tester,
    ) async {
      await _start(tester, mode: mode);
      final menu = find.byType(AppMenuButton);
      final icon = find.byIcon(Icons.menu_rounded);
      final bounds = tester.getRect(menu);
      expect(bounds, const Rect.fromLTWH(20, 56, 46, 46));
      expect(
        tester.getTopLeft(find.textContaining('WILUJENG')).dy,
        greaterThan(42),
      );
      final foreground = tester.widget<Icon>(icon).color;
      await _open(tester, 'Profil');
      expect(tester.getRect(menu), bounds);
      expect(tester.widget<Icon>(icon).color, foreground);
      if (mode == ThemeMode.dark) {
        expect(
          foreground,
          Theme.of(tester.element(menu)).colorScheme.onSurface,
        );
      }
    });
  }

  testWidgets('Profil pada layar lebar tetap memiliki jalan ke Beranda', (
    tester,
  ) async {
    await _start(tester);
    tester.view.physicalSize = const Size(820, 920);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.person));
    await tester.pumpAndSettle();
    expect(find.text('Masuk atau daftar'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.home_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Akses layanan'), findsOneWidget);
  });

  for (final service in {
    'Navigasi': NavigasiPage,
    'Trayek': TrayekPage,
    'Laporan': LaporanPage,
    'Edukasi': EducationPage,
  }.entries) {
    testWidgets('Back Android dari ${service.key} kembali ke Beranda', (
      tester,
    ) async {
      await _start(tester);
      if (service.value == LaporanPage) {
        tester
            .element(find.byType(NavigationBar))
            .read<AuthCubit>()
            .emit(
              const AuthState(
                token: 'test',
                user: AuthUser(
                  id: 1,
                  name: 'Wargi',
                  email: 'test@example.org',
                  role: 'passenger',
                ),
              ),
            );
        await tester.pump();
      }
      await _open(tester, service.key);
      expect(find.byType(service.value), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      await _systemBack(tester);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Akses layanan'), findsOneWidget);
      expect(find.byType(service.value), findsNothing);
    });
  }

  testWidgets('Back dari detail kembali ke daftar atau Beranda sesuai asal', (
    tester,
  ) async {
    const trayek = TrayekModel(
      id: 2,
      kodeTrayek: 'CMD-SDH-24',
      namaTrayek: 'Cimindi - Sederhana',
      latAsal: -6.9,
      lngAsal: 107.6,
      latTujuan: -6.91,
      lngTujuan: 107.62,
      daftarJalan: ['Cimindi'],
      tampilDiMenu: true,
      warnaAngkot: '#EF821D',
    );
    await _start(tester);
    await _open(tester, 'Trayek');
    await tester.pumpAndSettle();
    tester
        .element(find.byType(TrayekListView))
        .read<TrayekBloc>()
        .emit(const TrayekLoaded([trayek]));
    await tester.pumpAndSettle();
    expect(find.text('24'), findsOneWidget);
    await _open(tester, trayek.namaTrayek);
    expect(find.byType(TrayekDetailPage), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    final image = tester.widget<Image>(find.byType(Image));
    expect(
      image.image,
      const AssetImage('assets/images/angkot/CMD-SDH-24.png'),
    );
    await _systemBack(tester);
    expect(find.byType(TrayekPage), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await _systemBack(tester);
    expect(find.text('Trayek terakhir dilihat'), findsOneWidget);
    expect(find.text('24'), findsOneWidget);
    expect(find.text(trayek.kodeTrayek), findsNothing);
    await _open(tester, trayek.namaTrayek);
    expect(find.byType(TrayekDetailPage), findsOneWidget);
    await _systemBack(tester);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Akses layanan'), findsOneWidget);
  });

  testWidgets('Gambar angkot tersedia untuk kedua arah termasuk kode huruf', (
    tester,
  ) async {
    final assets = (await AssetManifest.loadFromAssetBundle(rootBundle))
        .listAssets();
    for (final pair in {
      'CMD-SDH-24': 'SDH-CMD-24',
      'GB-ST-14': 'ST-GB-14',
      'SRJ-ST-13': 'ST-SRJ-13',
      'BB-DYH': 'DYH-BB',
    }.entries) {
      for (final code in [pair.key, pair.value]) {
        final trayek = TrayekModel.fromJson({
          'id': 1,
          'kode_trayek': code,
          'gambar_url': pair.key,
          'tampil_di_menu': code == pair.key,
          'lat_asal': -6.9,
          'lng_asal': 107.6,
          'lat_tujuan': -6.91,
          'lng_tujuan': 107.62,
        });
        expect(trayek.kodeGambar, pair.key);
        expect(
          assets,
          contains('assets/images/angkot/${trayek.kodeGambar}.png'),
        );
        expect(trayek.kodeSingkat, code.substring(code.length - 2));
      }
    }
    expect(assets, contains('assets/images/angkot/default.png'));
  });
}
