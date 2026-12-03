import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_ngangkot/app/app_shell.dart';
import 'package:mobile_ngangkot/features/education/data/education_seed.dart';
import 'package:mobile_ngangkot/features/education/presentation/pages/education_page.dart';

void main() {
  Future<void> openEducation(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: EducationPage(onBack: () {})),
      ),
    );
  }

  testWidgets('Pencarian mencakup isi materi dan dapat dikosongkan', (
    tester,
  ) async {
    await openEducation(tester);
    await tester.enterText(find.byType(TextField), '  LOW PROFILE  ');
    await tester.pump();
    expect(find.text('1 materi ditemukan'), findsOneWidget);
    expect(
      find.textContaining('Tips Keamanan Saat Naik Angkot'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), 'tidak-ada-materi-ini');
    await tester.pump();
    expect(find.text('Materi tidak ditemukan'), findsOneWidget);
    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pump();
    expect(find.text('6 materi'), findsOneWidget);
  });

  testWidgets(
    'Ganti kategori menghapus pencarian dan menampilkan FAQ penumpang',
    (tester) async {
      await openEducation(tester);
      await tester.enterText(find.byType(TextField), 'tidak-ada-materi-ini');
      await tester.pump();
      await tester.tap(find.widgetWithText(ChoiceChip, 'FAQ'));
      await tester.pump();
      expect(find.text('4 materi'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      expect(find.textContaining('menjadi driver'), findsNothing);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Panduan'));
      await tester.pump();
      expect(find.text('6 materi'), findsOneWidget);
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
      await tester.pump();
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
