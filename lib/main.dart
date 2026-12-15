import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app/app_shell.dart';
import 'core/network/api_client.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/bloc/theme_bloc.dart';
import 'core/theme/bloc/theme_event.dart';
import 'core/theme/bloc/theme_state.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/education/data/education_local_storage.dart';
import 'features/education/data/education_repository.dart';
import 'features/education/presentation/cubit/education_cubit.dart';
import 'features/laporan/data/laporan_repository.dart';
import 'features/laporan/presentation/cubit/laporan_cubit.dart';
import 'features/routes/data/repositories/navigasi_repository.dart';
import 'features/routes/presentation/bloc/last_viewed_trayek_bloc.dart';
import 'features/routes/presentation/bloc/navigasi_bloc.dart';
import 'features/routes/presentation/pages/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final initialThemeMode = await EducationLocalStorage.loadInitialThemeMode();
  runApp(NgangkotApp(initialThemeMode: initialThemeMode));
}

class NgangkotApp extends StatelessWidget {
  const NgangkotApp({
    super.key,
    this.initialThemeMode = ThemeMode.light,
  });

  final ThemeMode initialThemeMode;

  @override
  Widget build(BuildContext context) {
    final apiClient = ApiClient();

    return MultiBlocProvider(
      providers: [
        BlocProvider<LastViewedTrayekBloc>(
          create: (_) => LastViewedTrayekBloc(),
        ),
        BlocProvider<ThemeBloc>(
          create: (_) {
            final bloc = ThemeBloc();
            if (initialThemeMode != ThemeMode.light) {
              bloc.add(ThemeModeChanged(initialThemeMode));
            }
            return bloc;
          },
        ),
        BlocProvider<NavigasiBloc>(
          create: (_) => NavigasiBloc(
            repository: NavigasiRepository(apiClient: apiClient),
          ),
        ),
        BlocProvider<EducationCubit>(
          create: (_) => EducationCubit(
            repository: EducationRepository(apiClient: apiClient),
          ),
        ),
        BlocProvider<AuthCubit>(
          create: (_) => AuthCubit(
            repository: AuthRepository(apiClient: apiClient),
          )..restoreSession(),
        ),
        BlocProvider<LaporanCubit>(
          create: (_) => LaporanCubit(
            repository: LaporanRepository(apiClient: apiClient),
          ),
        ),
      ],
      child: BlocBuilder<ThemeBloc, ThemeState>(
        builder: (context, state) {
          return MaterialApp(
            title: 'Ngangkot',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: ThemeData(
              useMaterial3: true,
              brightness: Brightness.dark,
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF2563EB),
                brightness: Brightness.dark,
              ),
            ),
            themeMode: state.themeMode,
            home: AppShell(
              homePageBuilder: (actions) => HomePage(
                onOpenRoutes: actions.openRoutes,
                onOpenJourney: actions.openJourney,
                onOpenAngkotSekitar: actions.openAngkotSekitar,
                onLoginRequired: actions.loginRequired,
                onOpenEducation: actions.openEducation,
                onOpenMenu: actions.openMenu,
              ),
              profilePage: const _ProfilePlaceholder(),
              themeMode: state.themeMode,
              onThemeChanged: (mode) {
                context.read<ThemeBloc>().add(ThemeModeChanged(mode));
                EducationLocalStorage.persistThemeMode(mode);
              },
            ),
          );
        },
      ),
    );
  }
}

class _ProfilePlaceholder extends StatelessWidget {
  const _ProfilePlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Profil')));
  }
}
