import 'package:flutter/material.dart';

import '../features/routes/presentation/maps/route_map_view.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/auth/data/models/auth_user.dart';
import '../features/auth/presentation/cubit/auth_cubit.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/education/presentation/pages/education_page.dart';
import '../features/laporan/presentation/pages/laporan_page.dart';

import '../features/routes/presentation/pages/trayek_page.dart';
import '../features/routes/presentation/pages/navigasi_page.dart';
import '../features/routes/presentation/widgets/saved_places_panel.dart';

enum AppPage {
  beranda,
  navigasi,
  profil,
  tersimpan,
  sekitar,
  trayek,
  laporan,
  edukasi,
}

/// Aksi yang bisa dipanggil dari widget Beranda.
class AppShellActions {
  const AppShellActions({
    required this.openRoutes,
    required this.openJourney,
    required this.openAngkotSekitar,
    required this.loginRequired,
    required this.openEducation,
    required this.openMenu,
  });

  final VoidCallback openRoutes;
  final VoidCallback openJourney;
  final VoidCallback openAngkotSekitar;
  final VoidCallback loginRequired;
  final VoidCallback openEducation;
  final VoidCallback openMenu;
}

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.homePageBuilder,
    required this.profilePage,
    required this.themeMode,
    required this.onThemeChanged,
  });

  final Widget Function(AppShellActions actions) homePageBuilder;
  final Widget profilePage;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppPage _selectedPage = AppPage.beranda;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  bool get _isTabletOrLarger => MediaQuery.sizeOf(context).width >= 600;

  static const _blue = Color(0xFF2563EB);

  static const _serviceItems = <({AppPage page, IconData icon, String label})>[
    (
      page: AppPage.tersimpan,
      icon: Icons.bookmark_border_rounded,
      label: 'Lokasi tersimpan',
    ),
    (
      page: AppPage.sekitar,
      icon: Icons.location_on_outlined,
      label: 'Angkot sekitar',
    ),
    (
      page: AppPage.trayek,
      icon: Icons.alt_route_rounded,
      label: 'Lihat trayek',
    ),
    (
      page: AppPage.laporan,
      icon: Icons.report_problem_outlined,
      label: 'Laporan saya',
    ),
    (page: AppPage.edukasi, icon: Icons.menu_book_outlined, label: 'Edukasi'),
  ];

  AppShellActions get _homeActions => AppShellActions(
    openRoutes: () => _selectPage(AppPage.trayek),
    openJourney: () => _selectPage(AppPage.navigasi),
    openAngkotSekitar: () => _selectPage(AppPage.sekitar),
    loginRequired: _handleHomeLaporanAction,
    openEducation: () => _selectPage(AppPage.edukasi),
    openMenu: _openDrawer,
  );

  void _openDrawer() {
    if (!_isTabletOrLarger) {
      _scaffoldKey.currentState?.openDrawer();
    }
  }

  void _selectPage(AppPage page) {
    if (page == AppPage.tersimpan &&
        context.read<AuthCubit?>()?.state.isAuthenticated != true) {
      _closeDrawerIfNeeded();
      _showLoginDialog(onSuccess: () => _selectPage(page));
      return;
    }

    if (page == AppPage.sekitar) {
      _closeDrawerIfNeeded();
      setState(() => _selectedPage = page);
      return;
    }

    setState(() => _selectedPage = page);
    _closeDrawerIfNeeded();
  }

  void _closeDrawerIfNeeded() {
    if (!_isTabletOrLarger && _scaffoldKey.currentState?.isDrawerOpen == true) {
      _scaffoldKey.currentState?.closeDrawer();
    }
  }

  void _handleHomeLaporanAction() {
    AuthCubit? authCubit;
    try {
      authCubit = context.read<AuthCubit>();
    } on ProviderNotFoundException {
      authCubit = null;
    }

    if (authCubit?.state.isAuthenticated == true) {
      _selectPage(AppPage.laporan);
      return;
    }

    _showLoginDialog(onSuccess: () => _selectPage(AppPage.laporan));
  }

  void _showLoginDialog({VoidCallback? onSuccess}) {
    AuthCubit? authCubit;
    try {
      authCubit = context.read<AuthCubit>();
    } on ProviderNotFoundException {
      authCubit = null;
    }

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final isDark = theme.brightness == Brightness.dark;
        final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
        final border = isDark
            ? const Color(0xFF334155)
            : const Color(0xFFE2E8F0);
        final textPrimary = isDark
            ? const Color(0xFFF8FAFC)
            : const Color(0xFF0F172A);
        final textSecondary = isDark
            ? const Color(0xFF94A3B8)
            : const Color(0xFF64748B);
        final iconBg = isDark
            ? const Color(0xFF1E3A8A).withValues(alpha: .45)
            : const Color(0xFFEFF6FF);

        return Dialog(
          backgroundColor: cardBg,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: border),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.lock_person_rounded,
                      color: _blue,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Login Diperlukan',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Silakan masuk dengan akun Ngangkot kamu untuk menggunakan fitur ini.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: textSecondary,
                            side: BorderSide(color: border),
                            minimumSize: const Size(0, 46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Nanti',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      if (authCubit != null) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: FilledButton(
                            onPressed: () async {
                              Navigator.pop(dialogContext);
                              final loggedIn = await Navigator.of(context)
                                  .push<bool>(
                                    MaterialPageRoute(
                                      builder: (_) => BlocProvider.value(
                                        value: authCubit!,
                                        child: const LoginPage(),
                                      ),
                                    ),
                                  );
                              if (loggedIn == true && mounted) {
                                onSuccess?.call();
                              }
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: _blue,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'Masuk / Daftar',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _currentPage() {
    switch (_selectedPage) {
      case AppPage.beranda:
        return widget.homePageBuilder(_homeActions);
      case AppPage.profil:
        return widget.profilePage;
      case AppPage.trayek:
        return const TrayekPage();
      case AppPage.navigasi:
        return NavigasiPage(onBack: () => _selectPage(AppPage.beranda));
      case AppPage.edukasi:
        return EducationPage(onBack: () => _selectPage(AppPage.beranda));
      case AppPage.sekitar:
        return NearbyAngkotMap(onBack: () => _selectPage(AppPage.beranda));
      case AppPage.laporan:
        return LaporanPage(onBack: () => _selectPage(AppPage.beranda));
      case AppPage.tersimpan:
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Kembali',
              onPressed: () => _selectPage(AppPage.beranda),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              children: [
                SavedPlacesPanel(
                  onSelect: (place) {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) => NavigasiPage(
                          initialDestination: place,
                          onBack: () => Navigator.pop(context),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_selectedPage == AppPage.sekitar) {
      return Scaffold(body: _currentPage());
    }
    if (_isTabletOrLarger) {
      return Scaffold(
        body: Row(
          children: [
            SizedBox(width: 88, child: _buildRail()),
            const VerticalDivider(width: 1),
            Expanded(child: _currentPage()),
          ],
        ),
      );
    }

    final hideGlobalAppBar =
        _selectedPage == AppPage.beranda ||
        _selectedPage == AppPage.profil ||
        _selectedPage == AppPage.trayek ||
        _selectedPage == AppPage.navigasi ||
        _selectedPage == AppPage.edukasi ||
        _selectedPage == AppPage.tersimpan ||
        _selectedPage == AppPage.laporan;

    return Scaffold(
      key: _scaffoldKey,
      appBar: hideGlobalAppBar
          ? null
          : AppBar(
              title: const Text(
                'ngangkot',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
      drawer: Drawer(child: SafeArea(child: _buildDrawer())),
      body: _selectedPage == AppPage.profil
          ? Stack(
              children: [
                Positioned.fill(child: _currentPage()),
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 14,
                  left: 20,
                  child: Material(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(13),
                    child: InkWell(
                      onTap: _openDrawer,
                      borderRadius: BorderRadius.circular(13),
                      child: const SizedBox(
                        width: 46,
                        height: 46,
                        child: Icon(
                          Icons.menu_rounded,
                          color: Color(0xFF102A43),
                          size: 25,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )
          : _currentPage(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedPage == AppPage.profil ? 1 : 0,
        onDestinationSelected: (index) {
          _selectPage(index == 0 ? AppPage.beranda : AppPage.profil);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    return Column(
      children: [
        _accountHeader(compact: false),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: _serviceItems.map((item) {
              return ListTile(
                leading: Icon(item.icon),
                title: Text(item.label),
                selected: _selectedPage == item.page,
                selectedColor: _blue,
                selectedTileColor: const Color(0xFFDBEAFE),
                onTap: () => _selectPage(item.page),
              );
            }).toList(),
          ),
        ),
        const Divider(height: 1),
        _themeControl(compact: false),
      ],
    );
  }

  Widget _buildRail() {
    final selectedIndex = _serviceItems.indexWhere(
      (item) => item.page == _selectedPage,
    );

    return Column(
      children: [
        _accountHeader(compact: true),
        const Divider(height: 1),
        Expanded(
          child: NavigationRail(
            minWidth: 86,
            extended: false,
            labelType: NavigationRailLabelType.all,
            selectedIndex: selectedIndex < 0 ? null : selectedIndex,
            onDestinationSelected: (index) {
              _selectPage(_serviceItems[index].page);
            },
            destinations: _serviceItems.map((item) {
              return NavigationRailDestination(
                icon: Icon(item.icon),
                selectedIcon: Icon(item.icon),
                label: Text(
                  item.label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 9),
                ),
              );
            }).toList(),
          ),
        ),
        const Divider(height: 1),
        IconButton(
          tooltip: widget.themeMode == ThemeMode.dark
              ? 'Mode terang'
              : 'Mode gelap',
          onPressed: () {
            widget.onThemeChanged(
              widget.themeMode == ThemeMode.dark
                  ? ThemeMode.light
                  : ThemeMode.dark,
            );
          },
          icon: Icon(
            widget.themeMode == ThemeMode.dark
                ? Icons.dark_mode_rounded
                : Icons.light_mode_rounded,
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _accountHeader({required bool compact}) {
    AuthUser? currentUser;
    try {
      currentUser = context.watch<AuthCubit>().state.user;
    } on ProviderNotFoundException {
      currentUser = null;
    }

    final displayName = currentUser?.name.isNotEmpty == true
        ? currentUser!.name
        : 'Wargi Bandung';
    final displayEmail = currentUser?.email.isNotEmpty == true
        ? currentUser!.email
        : 'guest@ngangkot.com';

    return Material(
      color: _blue,
      child: InkWell(
        onTap: () => _selectPage(AppPage.profil),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 20,
            vertical: compact ? 14 : 20,
          ),
          child: compact
              ? const Center(
                  child: CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person, color: _blue),
                  ),
                )
              : Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Colors.white,
                      child: Icon(Icons.person, color: _blue),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            displayEmail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFDBEAFE),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _themeControl({required bool compact}) {
    final isDark = widget.themeMode == ThemeMode.dark;

    if (compact) {
      return const SizedBox.shrink();
    }

    return SwitchListTile(
      secondary: Icon(
        isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
      ),
      title: const Text('Mode gelap'),
      value: isDark,
      onChanged: (enabled) {
        widget.onThemeChanged(enabled ? ThemeMode.dark : ThemeMode.light);
      },
    );
  }
}
