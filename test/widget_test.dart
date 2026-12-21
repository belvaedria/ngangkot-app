// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile_ngangkot/main.dart';

void main() {
  testWidgets('Ngangkot app displays its home screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const NgangkotApp());

    expect(find.text('Mau ke mana hari ini?'), findsOneWidget);
  });

  testWidgets(
    'Tamu perlu login untuk lokasi tersimpan dan bisa mengakses riwayat dari Profil',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const NgangkotApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lokasi tersimpan'));
      await tester.pumpAndSettle();
      expect(find.text('Login Diperlukan'), findsOneWidget);
      await tester.tap(find.text('Nanti'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Riwayat perjalanan'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada riwayat perjalanan.'), findsOneWidget);
    },
  );
}
