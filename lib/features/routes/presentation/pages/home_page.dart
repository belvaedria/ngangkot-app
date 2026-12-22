import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../../../../core/external_link.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../data/models/trayek_model.dart';
import '../bloc/last_viewed_trayek_bloc.dart';
import '../bloc/last_viewed_trayek_state.dart';
import '../maps/route_map_view.dart';
import '../route_colors.dart';
import '../widgets/angkot_map_download_button.dart';
import 'trayek_detail_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.onOpenRoutes,
    required this.onOpenJourney,
    required this.onOpenAngkotSekitar,
    required this.onLoginRequired,
    required this.onOpenEducation,
    required this.onOpenMenu,
  });

  final VoidCallback onOpenRoutes;
  final VoidCallback onOpenJourney;
  final VoidCallback onOpenAngkotSekitar;
  final VoidCallback onLoginRequired;
  final VoidCallback onOpenEducation;
  final VoidCallback onOpenMenu;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _WelcomeSection(onOpenMenu: onOpenMenu),
            const SizedBox(height: 16),
            _SearchButton(onTap: onOpenJourney),
            const SizedBox(height: 16),
            _MapPreview(onTap: onOpenAngkotSekitar),
            const SizedBox(height: 12),
            const _LastViewedTrayekCard(),
            const SizedBox(height: 22),
            _QuickAccessSection(
              onOpenRoutes: onOpenRoutes,
              onOpenJourney: onOpenJourney,
              onLoginRequired: onLoginRequired,
              onOpenEducation: onOpenEducation,
            ),
            const SizedBox(height: 22),
            const _TransportCard(
              icon: Icons.map_rounded,
              title: 'Rute Trayek Offline',
              subtitle: 'Lihat dan unduh rute offline angkot',
              link: ExternalLink.angkotMap,
              trailing: AngkotMapDownloadButton(),
            ),
            const SizedBox(height: 24),
            const _SectionHeading('Jelajahi transportasi umum'),
            const SizedBox(height: 4),
            Text(
              'Lihat moda transportasi umum Kota Bandung lainnya',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            const _TransportCard(
              icon: Icons.directions_bus_rounded,
              title: 'BEMO (Bandung Easy Mobility)',
              subtitle: 'Trans Metro Bandung, Bus Sekolah, dan BOSEH',
              link: ExternalLink.bemo,
            ),
            const SizedBox(height: 12),
            const _TransportCard(
              icon: Icons.directions_bus_filled_outlined,
              title: 'Metro Jabar Trans',
              subtitle: 'Bus dan Feeder dari Metro Jabar Trans',
              link: ExternalLink.metroJabarTrans,
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeSection extends StatelessWidget {
  const _WelcomeSection({required this.onOpenMenu});

  final VoidCallback onOpenMenu;

  @override
  Widget build(BuildContext context) {
    final name = context.select<AuthCubit, String>(
      (auth) => auth.state.greetingName,
    );
    final theme = Theme.of(context);
    final ink = theme.colorScheme.routeText;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 12, top: 2),
          child: Material(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(13),
            child: InkWell(
              onTap: onOpenMenu,
              borderRadius: BorderRadius.circular(13),
              child: SizedBox(
                width: 46,
                height: 46,
                child: Icon(Icons.menu_rounded, color: ink, size: 25),
              ),
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'WILUJENG SUMPING, ${name.toUpperCase()}!',
                  semanticsLabel: 'Wilujeng sumping, $name!',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.colorScheme.routeAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Mau ke mana hari ini?',
                  style: TextStyle(
                    color: ink,
                    fontSize: 28,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchButton extends StatelessWidget {
  const _SearchButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 14),
          decoration: BoxDecoration(
            border: Border.all(color: colors.routeBorder),
            borderRadius: BorderRadius.circular(17),
          ),
          child: Row(
            children: [
              Icon(Icons.search_rounded, color: colors.routeAccent, size: 22),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  'Cari lokasi, jalan, dan lainnya',
                  style: TextStyle(
                    color: colors.routeHint,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapPreview extends StatelessWidget {
  const _MapPreview({required this.onTap});

  final VoidCallback onTap;


  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(23),
      child: SizedBox(
        width: double.infinity,
        height: 210,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const NearbyAngkotMap(preview: true),
            Positioned(
              left: 12,
              bottom: 12,
              child: PointerInterceptor(child: Material(
                color: colors.mapControl.withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(12),
                elevation: 2,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 9,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.map_outlined,
                          color: colors.routeAccent,
                          size: 17,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          'Lihat angkot sekitar',
                          style: TextStyle(
                            color: colors.routeText,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )),
            ),
          ],
        ),
      ),
    );
  }
}

class _LastViewedTrayekCard extends StatelessWidget {
  const _LastViewedTrayekCard();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return BlocBuilder<LastViewedTrayekBloc, LastViewedTrayekState>(
      builder: (context, state) {
        final trayek =
            state is LastViewedTrayekLoaded ? state.trayek : null;

        return Material(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: trayek == null
                ? null
                : () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => TrayekDetailPage(
                          initialTrayek: trayek,
                        ),
                      ),
                    );
                  },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                border: Border.all(color: colors.routeBorder),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.history_rounded,
                    color: colors.routeAccent,
                    size: 19,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: trayek == null
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Trayek terakhir dilihat',
                                style: TextStyle(
                                  color: colors.routeText,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Belum ada trayek yang dilihat',
                                style: TextStyle(
                                  color: colors.routeHint,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          )
                        : _LastViewedTrayekInfo(trayek: trayek),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: trayek == null
                        ? colors.routeHint
                        : colors.routeAccent,
                    size: 21,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LastViewedTrayekInfo extends StatelessWidget {
  const _LastViewedTrayekInfo({required this.trayek});

  final TrayekModel trayek;

  @override
  Widget build(BuildContext context) {
    final badgeColor = trayekColor(trayek.warnaAngkot);
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Trayek terakhir dilihat',
          style: TextStyle(
            color: colors.routeHint,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                trayek.kodeTrayek,
                style: TextStyle(
                  color: textOnTrayek(badgeColor),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                trayek.namaTrayek,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.routeText,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickAccessSection extends StatelessWidget {
  const _QuickAccessSection({
    required this.onOpenRoutes,
    required this.onOpenJourney,
    required this.onLoginRequired,
    required this.onOpenEducation,
  });

  final VoidCallback onOpenRoutes;
  final VoidCallback onOpenJourney;
  final VoidCallback onLoginRequired;
  final VoidCallback onOpenEducation;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading('Akses layanan'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickAction(
                icon: Icons.map_outlined,
                label: 'Navigasi',
                background: const Color(0xFFFFF0B8),
                foreground: const Color(0xFF8B6510),
                onTap: onOpenJourney,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _QuickAction(
                icon: Icons.alt_route_rounded,
                label: 'Trayek',
                background: const Color(0xFFDCEEFF),
                foreground: const Color(0xFF1769A8),
                onTap: onOpenRoutes,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _QuickAction(
                icon: Icons.flag_outlined,
                label: 'Laporan',
                background: const Color(0xFFFDE0DA),
                foreground: const Color(0xFFAD4938),
                onTap: onLoginRequired,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _QuickAction(
                icon: Icons.shield_outlined,
                label: 'Edukasi',
                background: const Color(0xFFE9E0FA),
                foreground: const Color(0xFF6244A0),
                onTap: onOpenEducation,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: 13,
            horizontal: 2,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: foreground, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(
          color: theme.colorScheme.routeText,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
    );
  }
}

class _TransportCard extends StatelessWidget {
  const _TransportCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.link,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final ExternalLink link;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final accent = colors.routeAccent;
    return Material(
      color: dark ? colors.surfaceContainerHigh : const Color(0xFFEAF3FF),
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => link.open(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(15, 15, 6, 15),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 58,
                decoration: BoxDecoration(
                  color: dark
                      ? colors.primaryContainer
                      : const Color(0xFFB9D7FF),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Icon(
                  icon,
                  color: dark
                      ? colors.onPrimaryContainer
                      : const Color(0xFF174F97),
                  size: 27,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: colors.routeText,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: dark
                            ? colors.onSurfaceVariant
                            : const Color(0xFF536A81),
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              IconButtonTheme(
                data: IconButtonThemeData(
                  style: IconButton.styleFrom(foregroundColor: accent),
                ),
                child:
                    trailing ??
                    SizedBox(
                      width: 48,
                      child: Icon(
                        Icons.north_east_rounded,
                        color: accent,
                        size: 20,
                      ),
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
