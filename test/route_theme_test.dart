import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:mobile_ngangkot/core/theme/bloc/theme_bloc.dart';
import 'package:mobile_ngangkot/core/theme/bloc/theme_event.dart';
import 'package:mobile_ngangkot/features/routes/data/models/navigasi_response.dart';
import 'package:mobile_ngangkot/features/routes/data/models/trayek_model.dart';
import 'package:mobile_ngangkot/features/routes/presentation/bloc/last_viewed_trayek_bloc.dart';
import 'package:mobile_ngangkot/features/routes/presentation/bloc/navigasi_state.dart';
import 'package:mobile_ngangkot/features/routes/presentation/pages/trayek_detail_page.dart';
import 'package:mobile_ngangkot/features/routes/presentation/route_colors.dart';
import 'package:mobile_ngangkot/features/routes/presentation/widgets/navigasi_results_sheet.dart';
import 'package:mobile_ngangkot/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrast(Color foreground, Color background) {
  final a = foreground.computeLuminance();
  final b = background.computeLuminance();
  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
}

Color _surfaceBehind(WidgetTester tester, Finder label) {
  final containers = tester.widgetList<Container>(
    find.ancestor(of: label, matching: find.byType(Container)),
  );
  return containers
      .map((c) => c.decoration)
      .whereType<BoxDecoration>()
      .map((d) => d.color)
      .whereType<Color>()
      .first;
}

void main() {
  test('Kode dan label tetap terbaca untuk warna trayek terang dan gelap', () {
    for (final value in [
      '#ffffff',
      '#000000',
      '#3498db',
      '#2ecc71',
      '#e67e22',
      '#1abc9c',
      '#14265f',
    ]) {
      final route = trayekColor(value);
      expect(_contrast(textOnTrayek(route), route), greaterThanOrEqualTo(4.5));
      for (final background in [Colors.white, const Color(0xff20242e)]) {
        final fill = Color.alphaBlend(
          route.withValues(alpha: 0.12),
          background,
        );
        expect(
          _contrast(legibleTrayekColor(route, fill), fill),
          greaterThanOrEqualTo(4.5),
        );
      }
    }
  });

  testWidgets(
    'Detail trayek, nama jalan, dan tombol kembali memakai warna tema gelap',
    (tester) async {
      const trayek = TrayekModel(
        id: 1,
        kodeTrayek: 'GB-ST-14',
        namaTrayek: 'Gunung Batu - Stasiun Hall',
        latAsal: -6.9,
        lngAsal: 107.6,
        latTujuan: -6.91,
        lngTujuan: 107.62,
        daftarJalan: ['Terminal Gunung Batu', 'Jl. Gunung Batu'],
        tampilDiMenu: true,
        warnaAngkot: '#3498db',
      );
      final theme = ThemeData.dark();
      await tester.pumpWidget(
        BlocProvider(
          create: (_) => LastViewedTrayekBloc(),
          child: MaterialApp(
            theme: theme,
            home: const TrayekDetailPage(initialTrayek: trayek),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final title = find.text(trayek.namaTrayek);
      final sheet = _surfaceBehind(tester, title);
      expect(sheet, theme.colorScheme.surface);
      expect(
        _contrast(tester.widget<Text>(title).style!.color!, sheet),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(
          tester.widget<Text>(find.text('TITIK AWAL')).style!.color!,
          sheet,
        ),
        greaterThanOrEqualTo(4.5),
      );
      final icon = tester.widget<IconButton>(find.byType(IconButton).first);
      expect(
        _contrast(icon.color!, theme.colorScheme.mapControl),
        greaterThanOrEqualTo(4.5),
      );
      await tester.drag(find.byType(ListView), const Offset(0, -410));
      await tester.pumpAndSettle();
      final road = tester.element(find.text('Jl. Gunung Batu'));
      expect(
        _contrast(DefaultTextStyle.of(road).style.color!, sheet),
        greaterThanOrEqualTo(4.5),
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Peta, kontrol, dan kolom Navigasi mengikuti pergantian tema saat aktif',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const NgangkotApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cari lokasi, jalan, dan lainnya'));
      await tester.pump();
      // Let the new route cover the map preview on Beranda.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      final bloc = tester.element(find.byType(GoogleMap)).read<ThemeBloc>();
      for (final mode in [ThemeMode.dark, ThemeMode.light]) {
        bloc.add(ThemeModeChanged(mode));
        // Wait only for the theme transition. GPS can still be loading.
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        final map = tester.widget<GoogleMap>(find.byType(GoogleMap));
        if (mode == ThemeMode.dark) {
          expect(jsonDecode(map.style!), isNotEmpty);
        } else {
          expect(map.style, isNull);
        }
        final field = tester.widget<TextField>(find.byType(TextField).last);
        final panel = _surfaceBehind(tester, find.text('Tujuan'));
        expect(
          _contrast(field.style!.color!, panel),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrast(field.decoration!.hintStyle!.color!, panel),
          greaterThanOrEqualTo(4.5),
        );
        final fab = tester.widget<FloatingActionButton>(
          find.byType(FloatingActionButton),
        );
        expect(
          _contrast(fab.foregroundColor!, fab.backgroundColor!),
          greaterThanOrEqualTo(3),
        );
        expect(
          tester.getBottomLeft(find.byType(FloatingActionButton)).dy,
          lessThan(tester.getTopLeft(find.byType(ListView).last).dy),
        );
      }
    },
  );
  testWidgets(
    'Label pilihan, alternatif, dan chip trayek terbaca di kartu gelap',
    (tester) async {
      final controller = DraggableScrollableController();
      addTearDown(controller.dispose);
      final result = NavigasiResponse.fromJson({
        'success': true,
        'data': {
          'asal': {'lat': -6.9, 'lng': 107.6},
          'tujuan': {'lat': -6.91, 'lng': 107.62},
          'routes': [
            for (final variant in ['recommended', 'min_time'])
              {
                'variant': variant,
                'segments': [
                  {
                    'type': 'angkot',
                    'trayek_name': 'Cimindi - Sederhana',
                    'trayek_color': '#102A43',
                    'from': {'lat': -6.9, 'lng': 107.6},
                    'to': {'lat': -6.91, 'lng': 107.62},
                  },
                ],
              },
          ],
        },
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            body: NavigasiResultsSheet(
              controller: controller,
              state: NavigasiSuccess(result),
              hasBothEndpoints: true,
              destinationName: 'Stasiun Bandung',
              selectedRouteIndex: 0,
              bookmark: const SizedBox.shrink(),
              showSavedPlaces: false,
              onSelectRoute: (_, _) {},
              onSelectDestination: (_) {},
              onPickDestinationOnMap: () {},
              onRetrySearch: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final label in [
        'Paling direkomendasikan',
        'Alternatif lebih cepat',
        'Terbaik',
        'Cimindi - Sederhana',
      ]) {
        final text = find.text(label).first;
        final surface = label == 'Terbaik' || label == 'Cimindi - Sederhana'
            ? _surfaceBehind(tester, text)
            : (tester
                          .widget<AnimatedContainer>(
                            find
                                .ancestor(
                                  of: text,
                                  matching: find.byType(AnimatedContainer),
                                )
                                .first,
                          )
                          .decoration
                      as BoxDecoration)
                  .color!;
        expect(
          _contrast(tester.widget<Text>(text).style!.color!, surface),
          greaterThanOrEqualTo(4.5),
          reason: label,
        );
      }
    },
  );
}
