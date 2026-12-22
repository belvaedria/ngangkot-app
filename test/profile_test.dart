import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile_ngangkot/app/app_shell.dart';
import 'package:mobile_ngangkot/features/auth/data/auth_local_storage.dart';
import 'package:mobile_ngangkot/features/auth/data/models/auth_user.dart';
import 'package:mobile_ngangkot/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:mobile_ngangkot/features/auth/presentation/cubit/auth_state.dart';
import 'package:mobile_ngangkot/features/profile/presentation/pages/profile_info_page.dart';
import 'package:mobile_ngangkot/main.dart';

AuthUser _user(String name) =>
    AuthUser(id: 1, name: name, email: 'wargi@example.org', role: 'passenger');

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Sapaan hanya menampilkan nama depan dari sesi yang aktif', () {
    expect(const AuthState().greetingName, 'Wargi');
    expect(AuthState(user: _user('Nina')).greetingName, 'Wargi');
    for (final entry in {
      '  Raka   Dwi Putra ': 'Raka',
      'Nina': 'Nina',
      'Siti\tAminah': 'Siti',
      '   ': 'Wargi',
    }.entries) {
      final auth = AuthState(user: _user(entry.key), token: 'session');
      expect(auth.greetingName, entry.value);
    }
  });

  testWidgets('Beranda dan Profil mengikuti sesi yang dipulihkan dan logout', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const NgangkotApp());
    await tester.pumpAndSettle();
    expect(find.text('WILUJENG SUMPING, WARGI!'), findsOneWidget);
    final auth = tester.element(find.byType(AppShell)).read<AuthCubit>();
    await AuthLocalStorage().saveSession('session', _user('  Nisa  Amelia '));
    await auth.restoreSession();
    await tester.pumpAndSettle();
    expect(find.text('WILUJENG SUMPING, NISA!'), findsOneWidget);
    expect(find.text('WILUJENG SUMPING, WARGI!'), findsNothing);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Halo, Nisa!'), findsOneWidget);
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Halo, Wargi!'), findsOneWidget);
    await tester.tap(find.text('Beranda'));
    await tester.pumpAndSettle();
    expect(find.text('WILUJENG SUMPING, WARGI!'), findsOneWidget);
  });

  testWidgets(
    'Tamu bisa membaca kedua menu Profil dan kembali ke menu yang sama',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 690);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const NgangkotApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      for (final title in ['Kebijakan privasi', 'Visi dan misi']) {
        await tester.ensureVisible(find.text(title));
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
        expect(find.byType(ProfileInfoPage), findsOneWidget);
        expect(find.text('Login Diperlukan'), findsNothing);
        expect(find.text(title), findsOneWidget);
        if (title == 'Kebijakan privasi') {
          expect(find.text('Akun dan sesi masuk'), findsOneWidget);
          expect(find.text('Riwayat dan lokasi tersimpan'), findsOneWidget);
          expect(find.text('Laporan penumpang'), findsOneWidget);
          await tester.ensureVisible(find.text('Mengelola data'));
          await tester.pumpAndSettle();
          expect(find.text('Mengelola data').hitTestable(), findsOneWidget);
        } else {
          expect(find.text('Visi'), findsOneWidget);
          expect(find.text('Misi'), findsOneWidget);
          expect(find.textContaining('memilih trayek'), findsOneWidget);
        }
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Riwayat perjalanan'), findsOneWidget);
        expect(find.text('Tentang aplikasi'), findsOneWidget);
      }
    },
  );

  testWidgets(
    'Informasi Profil dapat digulir di layar sempit dengan tema gelap dan teks besar',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      for (final page in const [
        ProfileInfoPage.privacy(),
        ProfileInfoPage.visionMission(),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: MediaQuery(
              data: MediaQueryData.fromView(tester.view)
                  .copyWith(textScaler: TextScaler.linear(1.6)),
              child: page,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -400),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    },
  );
}
