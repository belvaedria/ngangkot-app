import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_ngangkot/core/external_link.dart';
import 'package:mobile_ngangkot/core/network/api_client.dart';
import 'package:mobile_ngangkot/features/routes/data/models/trayek_model.dart';
import 'package:mobile_ngangkot/features/routes/data/repositories/trayek_repository.dart';
import 'package:mobile_ngangkot/features/routes/presentation/bloc/trayek_bloc.dart';
import 'package:mobile_ngangkot/features/routes/presentation/bloc/trayek_state.dart';
import 'package:mobile_ngangkot/features/routes/presentation/widgets/trayek_list_view.dart';
import 'package:mobile_ngangkot/main.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  final opened = <String>[];

  Future<void> start(
    WidgetTester tester, {
    double width = 390,
    ThemeMode mode = ThemeMode.light,
  }) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 740);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(NgangkotApp(initialThemeMode: mode));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String title) async {
    final label = find.text(title);
    await tester.ensureVisible(label);
    await tester.pumpAndSettle();
    await tester.tap(label);
    await tester.pumpAndSettle();
  }

  setUp(() {
    opened.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          expect(call.method, 'launch');
          expect(call.arguments['useWebView'], isFalse);
          expect(call.arguments['useSafariVC'], isFalse);
          opened.add(call.arguments['url'] as String);
          return true;
        });
  });

  testWidgets('Peta dan moda lain terbuka di luar aplikasi tanpa login', (
    tester,
  ) async {
    await start(tester, width: 320);
    expect(find.text('Lihat semua'), findsNothing);
    expect(find.text('KENALI NGANGKOT'), findsNothing);
    expect(find.text('Edukasi'), findsOneWidget);
    expect(find.text('Lihat dan unduh rute offline angkot'), findsOneWidget);
    expect(find.byTooltip('Unduh peta angkot (PDF)'), findsOneWidget);
    expect(find.text('Jelajahi transportasi umum'), findsOneWidget);
    expect(
      find.text('Lihat moda transportasi umum Kota Bandung lainnya'),
      findsOneWidget,
    );
    expect(
      find.text('Trans Metro Bandung, Bus Sekolah, dan BOSEH'),
      findsOneWidget,
    );
    expect(find.text('Bus dan Feeder dari Metro Jabar Trans'), findsOneWidget);
    await tap(tester, 'Rute Trayek Offline');
    await tap(tester, 'BEMO (Bandung Easy Mobility)');
    await tap(tester, 'Metro Jabar Trans');
    expect(opened, [
      ExternalLink.angkotMap.url,
      'https://bemo.uptangkutan-bandung.id/',
      'https://mjt.trans.my.id/pis/web',
    ]);
    expect(Uri.parse(opened.first).path, endsWith('.pdf'));
  });

  testWidgets('Kartu dan judul Beranda mengikuti tema gelap', (tester) async {
    await start(tester, mode: ThemeMode.dark);
    final heading = find.text('Akses layanan');
    final colors = Theme.of(tester.element(heading)).colorScheme;
    expect(colors.brightness, Brightness.dark);
    for (final title in [
      'Trayek terakhir dilihat',
      'Akses layanan',
      'Rute Trayek Offline',
      'Jelajahi transportasi umum',
      'BEMO (Bandung Easy Mobility)',
      'Metro Jabar Trans',
    ]) {
      expect(
        tester.widget<Text>(find.text(title)).style?.color,
        colors.onSurface,
      );
    }
  });

  testWidgets(
    'Tombol unduh terpisah dari pratinjau dan bisa dicoba kembali saat offline',
    (tester) async {
      await start(tester);
      final download = find.byTooltip('Unduh peta angkot (PDF)');
      await tester.ensureVisible(download);
      await tester.pumpAndSettle();
      await tester.tap(download);
      await tester.pumpAndSettle();
      expect(opened, isEmpty);
      expect(find.textContaining('Gagal mengunduh peta'), findsOneWidget);
      final button = find.ancestor(
        of: find.byIcon(Icons.download_rounded),
        matching: find.byType(IconButton),
      );
      expect(tester.widget<IconButton>(button).onPressed, isNotNull);
    },
  );

  testWidgets('Tautan yang gagal dibuka memberi pesan dan tetap di Beranda', (
    tester,
  ) async {
    await start(tester);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => false,
    );
    await tap(tester, 'Metro Jabar Trans');
    expect(find.text('Tautan tidak dapat dibuka. Coba lagi.'), findsOneWidget);
    expect(find.text('Metro Jabar Trans'), findsOneWidget);
  });

  testWidgets(
    'Kredit FDTB muncul sekali setelah trayek terakhir dan bisa diketuk',
    (tester) async {
      final bloc = TrayekBloc(
        repository: TrayekRepository(apiClient: ApiClient()),
      );
      addTearDown(bloc.close);
      bloc.emit(
        TrayekLoaded(
          List.generate(
            15,
            (i) => TrayekModel(
              id: i,
              kodeTrayek: 'A$i',
              namaTrayek: 'Trayek $i',
              latAsal: -6.9,
              lngAsal: 107.6,
              latTujuan: -6.91,
              lngTujuan: 107.62,
              daftarJalan: const [],
              tampilDiMenu: true,
              warnaAngkot: '#2563EB',
            ),
          ),
        ),
      );
      await tester.pumpWidget(
        BlocProvider.value(
          value: bloc,
          child: const MaterialApp(home: Scaffold(body: TrayekListView())),
        ),
      );
      await tester.scrollUntilVisible(
        find.text('Transport for Bandung (FDTB)'),
        360,
      );
      await tester.pumpAndSettle();
      expect(find.text('Sumber informasi trayek'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Sumber informasi trayek')).dy,
        greaterThan(tester.getBottomLeft(find.text('Trayek 14')).dy),
      );
      await tap(tester, 'Transport for Bandung (FDTB)');
      expect(opened, ['https://linktr.ee/tfbandung']);
    },
  );

  testWidgets('Tentang aplikasi memuat versi, atribusi mobile, dan lisensi', (
    tester,
  ) async {
    PackageInfo.setMockInitialValues(
      appName: 'Ngangkot',
      packageName: 'mobile_ngangkot',
      version: '1.2.3',
      buildNumber: '12',
      buildSignature: '',
    );
    await start(tester);
    await tap(tester, 'Profil');
    await tap(tester, 'Tentang aplikasi');
    expect(find.text('Versi 1.2.3'), findsOneWidget);
    expect(find.text('Sumber data dan atribusi'), findsOneWidget);
    expect(find.textContaining('CC BY-NC'), findsOneWidget);
    expect(find.textContaining('OpenStreetMap'), findsNothing);
    await tap(tester, 'Transport for Bandung (FDTB)');
    await tap(tester, 'Google Maps Platform');
    expect(opened, [
      'https://linktr.ee/tfbandung',
      'https://mapsplatform.google.com/',
    ]);
    await tap(tester, 'Lisensi perangkat lunak');
    expect(find.byType(LicensePage), findsOneWidget);
  });
}
