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
import 'features/auth/presentation/cubit/auth_state.dart';
import 'features/auth/presentation/widgets/login_required_dialog.dart';
import 'features/education/data/education_local_storage.dart';
import 'features/education/data/education_repository.dart';
import 'features/education/presentation/cubit/education_cubit.dart';
import 'features/laporan/data/laporan_repository.dart';
import 'features/laporan/presentation/cubit/laporan_cubit.dart';
import 'features/profile/presentation/pages/profile_info_page.dart';
import 'features/routes/data/repositories/navigasi_repository.dart';
import 'features/routes/data/repositories/places_repository.dart';
import 'features/routes/presentation/bloc/last_viewed_trayek_bloc.dart';
import 'features/routes/presentation/bloc/navigasi_bloc.dart';
import 'features/routes/presentation/bloc/saved_places_cubit.dart';
import 'features/routes/presentation/pages/home_page.dart';
import 'features/routes/presentation/pages/search_history_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final initialThemeMode = await EducationLocalStorage.loadInitialThemeMode();
  runApp(NgangkotApp(initialThemeMode: initialThemeMode));
}

class NgangkotApp extends StatelessWidget {
  const NgangkotApp({super.key, this.initialThemeMode = ThemeMode.light});

  final ThemeMode initialThemeMode;

  @override
  Widget build(BuildContext context) {
    final apiClient = ApiClient();

    return MultiBlocProvider(
      providers: [
        RepositoryProvider<PlacesRepository>(
          create: (_) => PlacesRepository(apiClient: apiClient),
        ),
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
        BlocProvider<EducationCubit>(
          create: (_) => EducationCubit(
            repository: EducationRepository(apiClient: apiClient),
          ),
        ),
        BlocProvider<AuthCubit>(
          create: (_) =>
              AuthCubit(repository: AuthRepository(apiClient: apiClient))
                ..restoreSession(),
        ),
        BlocProvider<NavigasiBloc>(
          create: (context) {
            final auth = context.read<AuthCubit>();
            return NavigasiBloc(
              repository: NavigasiRepository(
                apiClient: apiClient,
                currentToken: () => auth.state.token,
              ),
            );
          },
        ),
        BlocProvider<SavedPlacesCubit>(
          create: (context) =>
              SavedPlacesCubit(context.read<NavigasiBloc>().repository),
        ),
        BlocProvider<LaporanCubit>(
          create: (_) =>
              LaporanCubit(repository: LaporanRepository(apiClient: apiClient)),
        ),
      ],
      child: BlocListener<AuthCubit, AuthState>(
        listenWhen: (previous, current) => previous.token != current.token,
        listener: (context, state) {
          context.read<NavigasiBloc>().repository.clearGuestHistory();
          context.read<SavedPlacesCubit>().refresh();
        },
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
                profilePage: const _ProfilePage(),
                themeMode: state.themeMode,
                onThemeChanged: (mode) {
                  context.read<ThemeBloc>().add(ThemeModeChanged(mode));
                  EducationLocalStorage.persistThemeMode(mode);
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ProfilePage extends StatelessWidget {
  const _ProfilePage();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final auth = context.watch<AuthCubit>().state;
    final user = auth.isAuthenticated ? auth.user : null;

    Widget infoTile(IconData icon, ProfileInfoPage page) {
      return ListTile(
        leading: Icon(icon, color: colors.primary),
        title: Text(page.title),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () =>
            Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => page)),
      );
    }

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 76, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF103D7A),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    border: Border.all(color: Colors.white24),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Halo, ${auth.greetingName}!',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  user?.email ??
                      'Masuk untuk menyimpan riwayat perjalanan dan lokasi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFFDCEAFF)),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFA3C8FA),
                      foregroundColor: const Color(0xFF103D7A),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      if (user == null) {
                        requireLogin(context);
                      } else {
                        context.read<AuthCubit>().logout();
                      }
                    },
                    child: Text(user == null ? 'Masuk atau daftar' : 'Keluar'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: colors.outlineVariant),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.history_rounded, color: colors.primary),
                  title: const Text('Riwayat perjalanan'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    if (!await requireLogin(context) || !context.mounted) {
                      return;
                    }
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const SearchHistoryPage(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                infoTile(
                  Icons.privacy_tip_outlined,
                  const ProfileInfoPage.privacy(),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                infoTile(
                  Icons.flag_outlined,
                  const ProfileInfoPage.visionMission(),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: Icon(
                    Icons.info_outline_rounded,
                    color: colors.primary,
                  ),
                  title: const Text('Tentang aplikasi'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'Ngangkot',
                    children: const [
                      Text('Aplikasi informasi dan navigasi angkot Bandung.'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
