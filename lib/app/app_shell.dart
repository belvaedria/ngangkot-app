import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/auth/data/models/auth_user.dart';
import '../features/auth/presentation/cubit/auth_cubit.dart';
import '../features/auth/presentation/widgets/login_required_dialog.dart';
import '../features/education/presentation/pages/education_page.dart';
import '../features/laporan/presentation/pages/laporan_page.dart';
import '../features/routes/presentation/maps/route_map_view.dart';
import '../features/routes/presentation/pages/navigasi_page.dart';
import '../features/routes/presentation/pages/trayek_page.dart';
import '../features/routes/presentation/widgets/saved_places_panel.dart';
import 'app_menu_button.dart';

enum _Service { navigasi, tersimpan, sekitar, trayek, laporan, edukasi }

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
  bool _showProfile = false;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  bool get _isTabletOrLarger => MediaQuery.sizeOf(context).width >= 600;

  static const _blue = Color(0xFF2563EB);

  static const _serviceItems = <({_Service page, IconData icon, String label})>[
    (
      page: _Service.tersimpan,
      icon: Icons.bookmark_border_rounded,
      label: 'Lokasi tersimpan',
    ),
    (
      page: _Service.sekitar,
      icon: Icons.location_on_outlined,
      label: 'Angkot sekitar',
    ),
    (
      page: _Service.trayek,
      icon: Icons.alt_route_rounded,
      label: 'Lihat trayek',
    ),
    (
      page: _Service.laporan,
      icon: Icons.report_problem_outlined,
      label: 'Laporan saya',
    ),
    (page: _Service.edukasi, icon: Icons.menu_book_outlined, label: 'Edukasi'),
  ];

  AppShellActions get _homeActions => AppShellActions(
    openRoutes: () => _openService(_Service.trayek),
    openJourney: () => _openService(_Service.navigasi),
    openAngkotSekitar: () => _openService(_Service.sekitar),
    loginRequired: _handleHomeLaporanAction,
    openEducation: () => _openService(_Service.edukasi),
    openMenu: _openDrawer,
  );

  void _openDrawer() {
    if (!_isTabletOrLarger) {
      _scaffoldKey.currentState?.openDrawer();
    }
  }

  void _selectTab({required bool profile}) {
    _closeDrawerIfNeeded();
    setState(() => _showProfile = profile);
  }

  Future<void> _openService(_Service page) async {
    _closeDrawerIfNeeded();
    if (page == _Service.tersimpan) {
      if (!await requireLogin(context) || !mounted) return;
    }

    // Each service owns a route so Android Back can return to its opener.
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (context) => _buildService(context, page)),
    );
  }

  void _closeDrawerIfNeeded() {
    if (!_isTabletOrLarger && _scaffoldKey.currentState?.isDrawerOpen == true) {
      _scaffoldKey.currentState?.closeDrawer();
    }
  }

  Future<void> _handleHomeLaporanAction() async {
    if (await requireLogin(context) && mounted) {
      _openService(_Service.laporan);
    }
  }

  Widget _buildService(BuildContext context, _Service page) {
    void goBack() => Navigator.of(context).maybePop();

    switch (page) {
      case _Service.trayek:
        return const TrayekPage();
      case _Service.navigasi:
        return NavigasiPage(onBack: goBack);
      case _Service.edukasi:
        return Scaffold(body: EducationPage(onBack: goBack));
      case _Service.sekitar:
        return Scaffold(body: NearbyAngkotMap(onBack: goBack));
      case _Service.laporan:
        return Scaffold(body: LaporanPage(onBack: goBack));
      case _Service.tersimpan:
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Kembali',
              onPressed: goBack,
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
    final tab = _showProfile
        ? widget.profilePage
        : widget.homePageBuilder(_homeActions);
    if (_isTabletOrLarger) {
      return Scaffold(
        body: Row(
          children: [
            SizedBox(width: 88, child: _buildRail()),
            const VerticalDivider(width: 1),
            Expanded(child: tab),
          ],
        ),
      );
    }

    final padding = MediaQuery.paddingOf(context);
    return Scaffold(
      key: _scaffoldKey,
      drawer: Drawer(child: SafeArea(child: _buildDrawer())),
      body: _showProfile
          ? Stack(
              children: [
                Positioned.fill(child: tab),
                Positioned(
                  top: padding.top + 14,
                  left: padding.left + 20,
                  child: AppMenuButton(onPressed: _openDrawer),
                ),
              ],
            )
          : tab,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _showProfile ? 1 : 0,
        onDestinationSelected: (index) => _selectTab(profile: index == 1),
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
                onTap: () => _openService(item.page),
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
    return Column(
      children: [
        _accountHeader(compact: true),
        const Divider(height: 1),
        Expanded(
          child: NavigationRail(
            minWidth: 86,
            extended: false,
            labelType: NavigationRailLabelType.all,
            selectedIndex: null,
            onDestinationSelected: (index) {
              _openService(_serviceItems[index].page);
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

    // On wide layouts the rail replaces the Beranda and Profil tabs.
    final backToHome = compact && _showProfile;
    return Material(
      color: _blue,
      child: InkWell(
        onTap: () => _selectTab(profile: !backToHome),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 20,
            vertical: compact ? 14 : 20,
          ),
          child: compact
              ? Center(
                  child: CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Icon(
                      backToHome ? Icons.home_rounded : Icons.person,
                      color: _blue,
                      semanticLabel: backToHome ? 'Beranda' : 'Profil',
                    ),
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
