import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile_ngangkot/core/network/api_client.dart';
import 'package:mobile_ngangkot/features/auth/data/auth_local_storage.dart';
import 'package:mobile_ngangkot/features/auth/data/auth_repository.dart';
import 'package:mobile_ngangkot/features/auth/data/models/auth_user.dart';
import 'package:mobile_ngangkot/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:mobile_ngangkot/features/auth/presentation/cubit/auth_state.dart';
import 'package:mobile_ngangkot/features/auth/presentation/pages/login_page.dart';
import 'package:mobile_ngangkot/features/laporan/data/laporan_local_storage.dart';
import 'package:mobile_ngangkot/features/laporan/data/laporan_repository.dart';
import 'package:mobile_ngangkot/features/laporan/data/models/laporan_item.dart';
import 'package:mobile_ngangkot/features/laporan/presentation/cubit/laporan_cubit.dart';
import 'package:mobile_ngangkot/features/laporan/presentation/cubit/laporan_state.dart';
import 'package:mobile_ngangkot/features/laporan/presentation/pages/laporan_page.dart';

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository() : super(apiClient: ApiClient());

  final AuthLocalStorage _storage = AuthLocalStorage();

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final user = AuthUser(
      id: 10,
      name: 'Sabil Wargi',
      email: email.trim(),
      role: 'passenger',
    );
    await _storage.saveSession('token-abc', user);
    return AuthSession(token: 'token-abc', user: user);
  }

  @override
  Future<AuthSession> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final user = AuthUser(
      id: 11,
      name: name.trim(),
      email: email.trim(),
      role: 'passenger',
    );
    await _storage.saveSession('token-reg', user);
    return AuthSession(token: 'token-reg', user: user);
  }

  @override
  Future<void> logout() => _storage.clearSession();
}

class _FakeLaporanRepository extends LaporanRepository {
  _FakeLaporanRepository({
    required this.sampleOwn,
    required this.samplePublic,
  }) : super(apiClient: ApiClient());

  final List<LaporanItem> sampleOwn;
  final List<LaporanItem> samplePublic;

  @override
  Future<PublicReportsResult> fetchPublicReports() async {
    return PublicReportsResult(
      categories: const [
        LaporanCategoryInfo(
          code: 'tarif',
          label: 'Tarif',
          description: 'Ongkos tidak sesuai atau tidak jelas.',
          total: 1,
          answeredCount: 1,
        ),
        LaporanCategoryInfo(
          code: 'perilaku_pengemudi',
          label: 'Perilaku Pengemudi',
          description: 'Cara berkendara atau sikap pengemudi.',
          total: 0,
        ),
        LaporanCategoryInfo(
          code: 'waktu_ngetem',
          label: 'Waktu Ngetem',
          description: 'Waktu tunggu terlalu lama.',
          total: 0,
        ),
        LaporanCategoryInfo(
          code: 'kondisi_kendaraan',
          label: 'Kondisi Kendaraan',
          description: 'Kelayakan fisik dan kebersihan kabin angkot.',
          total: 0,
        ),
      ],
      items: samplePublic,
      fromApi: true,
    );
  }

  @override
  Future<OwnReportsResult> fetchOwnReports() async {
    return OwnReportsResult(
      summary: const LaporanSummary(
        total: 2,
        pending: 1,
        diproses: 0,
        selesai: 1,
      ),
      items: sampleOwn,
      fromApi: true,
    );
  }

  @override
  Future<LaporanItem> createLaporan({
    required String judul,
    required String isi,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    final item = LaporanItem(
      id: 99,
      judul: judul,
      isi: isi,
      status: 'pending',
      statusLabel: 'Menunggu',
      kategoriKeluhan: 'tarif',
      kategoriLabel: 'Tarif',
      canEdit: true,
    );
    sampleOwn.insert(0, item);
    return item;
  }

  @override
  Future<void> deleteLaporan(int id) async {
    sampleOwn.removeWhere((item) => item.id == id);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('AuthLocalStorage & AuthCubit menyimpan dan memulihkan sesi', () async {
    final cubit = AuthCubit(repository: _FakeAuthRepository());
    final ok = await cubit.login(
      email: 'sabil@example.com',
      password: 'password123',
    );
    expect(ok, isTrue);
    expect(cubit.state.isAuthenticated, isTrue);
    expect(cubit.state.user?.name, 'Sabil Wargi');

    final restoredCubit = AuthCubit(repository: _FakeAuthRepository());
    await restoredCubit.restoreSession();
    expect(restoredCubit.state.isAuthenticated, isTrue);
    expect(restoredCubit.state.user?.email, 'sabil@example.com');

    await restoredCubit.logout();
    expect(restoredCubit.state.isAuthenticated, isFalse);

    await cubit.close();
    await restoredCubit.close();
  });

  test('LaporanLocalStorage & LaporanCubit mengelola cache dan filter kategori', () async {
    final storage = LaporanLocalStorage();
    final samplePublic = [
      const LaporanItem(
        id: 1,
        judul: 'Ongkos tidak dijelaskan di awal',
        isi: 'Supir meminta ongkos melebihi perkiraan jarak dekat.',
        status: 'selesai',
        statusLabel: 'Selesai',
        kategoriKeluhan: 'tarif',
        kategoriLabel: 'Tarif',
        tanggapanAdmin: 'Sudah kami tindak lanjuti ke pengurus trayek.',
      ),
    ];
    await storage.cachePublicReports(
      samplePublic,
      LaporanRepository.defaultPublicCategories,
    );
    final cached = await storage.getCachedPublicReports();
    expect(cached.items.length, 1);

    final cubit = LaporanCubit(
      repository: _FakeLaporanRepository(
        sampleOwn: [
          const LaporanItem(
            id: 2,
            judul: 'Laporan menunggu',
            isi: 'Angkot berhenti cukup lama di persimpangan.',
            status: 'pending',
            statusLabel: 'Menunggu',
            kategoriKeluhan: 'waktu_ngetem',
            kategoriLabel: 'Waktu Ngetem',
            canEdit: true,
          ),
        ],
        samplePublic: samplePublic,
      ),
    );

    await cubit.initialize(isAuthenticated: true);
    expect(cubit.state.ownReports.length, 1);
    expect(cubit.state.publicCategories.length, 4);

    await cubit.selectTab(LaporanTab.publik);
    cubit.selectPublicCategory('tarif');
    expect(cubit.state.filteredPublicReports.length, 1);
    expect(cubit.state.filteredPublicReports.first.pelapor, 'Anonim');
    await cubit.close();
  });

  test('Pesan gagal daftar hanya berlaku di form Daftar', () {
    const message = 'Email sudah terdaftar.';
    const state = AuthState(
      failure: (form: AuthForm.register, message: message),
    );

    expect(state.errorFor(AuthForm.register), message);
    expect(state.errorFor(AuthForm.login), isNull);
    expect(state.copyWith(clearError: true).errorFor(AuthForm.register), isNull);
  });

  testWidgets('LoginPage & RegisterPage validasi form dan tampil rapi di Dark Mode', (
    tester,
  ) async {
    final authCubit = AuthCubit(repository: _FakeAuthRepository());
    addTearDown(authCubit.close);

    await tester.pumpWidget(
      BlocProvider.value(
        value: authCubit,
        child: MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: const LoginPage(),
        ),
      ),
    );

    expect(find.text('Selamat Datang'), findsOneWidget);
    expect(find.text('Masuk Sekarang'), findsOneWidget);

    await tester.tap(find.text('Daftar Akun Baru'));
    await tester.pumpAndSettle();

    expect(find.text('Buat Akun Baru'), findsOneWidget);
    expect(find.text('Daftar Sekarang'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LaporanPage mendukung mode tamu Laporan Publik dan CRUD saat login', (
    tester,
  ) async {
    final authCubit = AuthCubit(repository: _FakeAuthRepository());
    final laporanCubit = LaporanCubit(
      repository: _FakeLaporanRepository(
        sampleOwn: [
          const LaporanItem(
            id: 10,
            judul: 'Kursi penumpang sobek',
            isi: 'Bagian kursi belakang rusak dan perlu perbaikan segera.',
            status: 'pending',
            statusLabel: 'Menunggu',
            kategoriKeluhan: 'kondisi_kendaraan',
            kategoriLabel: 'Kondisi Kendaraan',
            canEdit: true,
          ),
          const LaporanItem(
            id: 11,
            judul: 'Tarif sesuai jarak',
            isi: 'Laporan tarif sudah ditindaklanjuti oleh admin trayek.',
            status: 'selesai',
            statusLabel: 'Selesai',
            kategoriKeluhan: 'tarif',
            kategoriLabel: 'Tarif',
            tanggapanAdmin: 'Terima kasih atas laporannya.',
            canEdit: false,
          ),
        ],
        samplePublic: [
          const LaporanItem(
            id: 20,
            judul: 'Ongkos melebihi tarif wajar',
            isi: 'Penumpang diminta membayar lebih untuk jarak pendek.',
            status: 'selesai',
            statusLabel: 'Selesai',
            kategoriKeluhan: 'tarif',
            kategoriLabel: 'Tarif',
            tanggapanAdmin: 'Sudah diimbau melalui pengurus trayek.',
            pelapor: 'Anonim',
          ),
        ],
      ),
    );
    addTearDown(authCubit.close);
    addTearDown(laporanCubit.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: authCubit),
          BlocProvider.value(value: laporanCubit),
        ],
        child: MaterialApp(
          home: Scaffold(body: LaporanPage(onBack: () {})),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Masuk untuk Melihat & Mengirim Laporan'), findsOneWidget);

    await tester.tap(find.text('Laporan Publik'));
    await tester.pumpAndSettle();

    expect(find.text('Tarif'), findsOneWidget);
    expect(find.text('Kondisi Kendaraan'), findsOneWidget);

    await tester.ensureVisible(find.text('Tarif'));
    await tester.tap(find.text('Tarif'));
    await tester.pumpAndSettle();

    expect(find.text('Anonim'), findsOneWidget);
    expect(find.text('Ongkos melebihi tarif wajar'), findsOneWidget);

    await authCubit.login(email: 'sabil@example.com', password: 'password123');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Laporan Saya'));
    await tester.tap(find.text('Laporan Saya'));
    await tester.pumpAndSettle();

    expect(find.text('Buat Laporan Baru'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Hapus'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
