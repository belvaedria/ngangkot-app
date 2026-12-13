import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile_ngangkot/app/app_shell.dart';
import 'package:mobile_ngangkot/features/education/data/education_seed.dart';
import 'package:mobile_ngangkot/features/education/presentation/pages/education_page.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> openEducation(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: EducationPage(onBack: () {})),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Pencarian mencakup isi materi dan dapat dikosongkan', (
    tester,
  ) async {
    await openEducation(tester);
    await tester.enterText(find.byType(TextField), '  LOW PROFILE  ');
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Tips Keamanan Saat Naik Angkot'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), 'tidak-ada-materi-ini');
    await tester.pumpAndSettle();
    expect(find.text('Materi tidak ditemukan'), findsOneWidget);
    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Tips Naik Angkot untuk Pemula'),
      findsOneWidget,
    );
  });

  testWidgets(
    'Ganti kategori menampilkan FAQ Accordion penumpang dan Panduan',
    (tester) async {
      await openEducation(tester);
      await tester.ensureVisible(find.text('FAQ'));
      await tester.tap(find.text('FAQ'));
      await tester.pumpAndSettle();

      expect(find.textContaining('tarif naik angkot'), findsOneWidget);
      expect(find.textContaining('menjadi driver'), findsNothing);

      final faqQuestion = find.textContaining('Bagaimana cara bayar ongkos');
      await tester.ensureVisible(faqQuestion);
      await tester.tap(faqQuestion);
      await tester.pumpAndSettle();
      expect(find.textContaining('sistem estafet'), findsWidgets);

      await tester.ensureVisible(find.text('Panduan'));
      await tester.tap(find.text('Panduan'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Panduan Lengkap Naik Angkot Pertama Kali'),
        findsOneWidget,
      );
    },
  );

  testWidgets('Detail memuat bacaan lengkap dan dapat ditutup', (tester) async {
    await openEducation(tester);
    final openButton = find.text('Baca selengkapnya').first;
    await tester.ensureVisible(openButton);
    await tester.tap(openButton);
    await tester.pumpAndSettle();
    expect(find.text(educationArticles.first.content), findsOneWidget);
    expect(find.byTooltip('Tutup bacaan'), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup bacaan'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Tutup bacaan'), findsNothing);
  });

  testWidgets(
    'Layar sempit dan teks besar tidak overflow, tema gelap didukung',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: Scaffold(body: EducationPage(onBack: () {})),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Menu bersama membuka Edukasi dan tombol kembali menuju Beranda',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AppShell(
            homePageBuilder: (actions) => Center(
              child: TextButton(
                onPressed: actions.openEducation,
                child: const Text('Buka Edukasi dari Beranda'),
              ),
            ),
            profilePage: const SizedBox(),
            themeMode: ThemeMode.light,
            onThemeChanged: (_) {},
          ),
        ),
      );
      await tester.tap(find.text('Buka Edukasi dari Beranda'));
      await tester.pumpAndSettle();
      expect(find.byType(EducationPage), findsOneWidget);
      expect(
        find.text('Panduan aplikasi dan tips menaiki angkot.'),
        findsNothing,
      );
      await tester.tap(find.byTooltip('Kembali ke Beranda'));
      await tester.pumpAndSettle();
      expect(find.text('Buka Edukasi dari Beranda'), findsOneWidget);
    },
  );
}
