import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/external_link.dart';

class NgangkotAboutPage extends StatelessWidget {
  const NgangkotAboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Tentang aplikasi')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              children: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF103D7A),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.directions_bus_rounded,
                      color: Colors.white,
                      size: 36,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Ngangkot',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                FutureBuilder<PackageInfo>(
                  future: PackageInfo.fromPlatform(),
                  builder: (context, snapshot) {
                    final version = snapshot.data?.version;
                    if (version == null || version.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Text(
                      'Versi $version',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                const Text(
                  'Ngangkot membantu kamu mencari rute, memilih trayek, dan '
                  'menemukan angkot di sekitar untuk bepergian di Bandung.',
                  textAlign: TextAlign.center,
                  style: TextStyle(height: 1.5),
                ),
                const SizedBox(height: 28),
                Semantics(
                  header: true,
                  child: Text(
                    'Sumber data dan atribusi',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card.outlined(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: const Column(
                    children: [
                      _SourceTile(
                        title: 'Transport for Bandung (FDTB)',
                        description:
                            'Ngangkot mengolah informasi trayek dari '
                            'Peta Angkutan Kota Bandung terbitan Forum Diskusi '
                            'Transportasi Bandung, Juni 2023. Peta asli menggunakan '
                            'lisensi Creative Commons Atribusi-NonKomersial (CC BY-NC). '
                            'Rute di lapangan dapat berubah.',
                        link: ExternalLink.transportForBandung,
                      ),
                      Divider(height: 1, indent: 16, endIndent: 16),
                      _SourceTile(
                        title: 'Google Maps Platform',
                        description:
                            'Google Maps menampilkan peta perjalanan. '
                            'Google Places membantu kamu mencari alamat dan tujuan.',
                        link: ExternalLink.googleMaps,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: Icon(
                    Icons.description_outlined,
                    color: colors.primary,
                  ),
                  title: const Text('Lisensi perangkat lunak'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'Ngangkot',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.title,
    required this.description,
    required this.link,
  });

  final String title;
  final String description;
  final ExternalLink link;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => link.open(context),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.north_east_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
