import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../data/models/navigasi_response.dart';
import '../../data/models/navigasi_segment.dart';
import '../bloc/navigasi_state.dart';

class PopularDestination {
  final String name;
  final String address;
  final LatLng location;

  const PopularDestination({
    required this.name,
    required this.address,
    required this.location,
  });
}

const List<PopularDestination> kPopularDestinations = [
  PopularDestination(
    name: 'Braga City Walk',
    address: 'Jl. Braga No. 99-101, Sumur Bandung',
    location: LatLng(-6.9178, 107.6095),
  ),
  PopularDestination(
    name: 'Stasiun Bandung',
    address: 'Jl. Kebon Kawung No. 43, Cicendo',
    location: LatLng(-6.9126, 107.6024),
  ),
  PopularDestination(
    name: 'Gedung Sate',
    address: 'Jl. Diponegoro No. 22, Citarum',
    location: LatLng(-6.9025, 107.6188),
  ),
  PopularDestination(
    name: 'Universitas Padjadjaran Dipatiukur',
    address: 'Jl. Dipati Ukur No. 35, Coblong',
    location: LatLng(-6.8965, 107.6186),
  ),
  PopularDestination(
    name: 'Alun-Alun Bandung',
    address: 'Jl. Asia Afrika, Regol',
    location: LatLng(-6.9218, 107.6071),
  ),
];

class NavigasiResultsSheet extends StatelessWidget {
  const NavigasiResultsSheet({
    super.key,
    required this.controller,
    required this.state,
    required this.hasBothEndpoints,
    required this.loadingLocation,
    required this.destinationName,
    required this.selectedRouteIndex,
    required this.onSelectRoute,
    required this.onSelectPopularDestination,
    required this.onPickDestinationOnMap,
    required this.onRetrySearch,
  });

  static const Color _blue = Color(0xFF1769E0);
  static const Color _ink = Color(0xFF102A43);
  static const Color _muted = Color(0xFF667B91);
  static const Color _line = Color(0xFFDCE7F4);

  final DraggableScrollableController controller;
  final NavigasiState state;
  final bool hasBothEndpoints;
  final bool loadingLocation;
  final String destinationName;
  final int selectedRouteIndex;
  final void Function(NavigasiRoute route, int index) onSelectRoute;
  final ValueChanged<PopularDestination> onSelectPopularDestination;
  final VoidCallback onPickDestinationOnMap;
  final VoidCallback onRetrySearch;

  @override
  Widget build(BuildContext context) {
    final isResultPhase =
        hasBothEndpoints ||
        state is NavigasiLoading ||
        state is NavigasiSuccess ||
        state is NavigasiEmpty ||
        state is NavigasiError;

    return DraggableScrollableSheet(
      key: ValueKey<bool>(isResultPhase),
      controller: controller,
      initialChildSize: isResultPhase ? 0.44 : 0.30,
      minChildSize: isResultPhase ? 0.16 : 0.13,
      maxChildSize: isResultPhase ? 0.85 : 0.62,
      snap: true,
      snapSizes: isResultPhase
          ? const [0.16, 0.44, 0.85]
          : const [0.13, 0.30, 0.62],
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
            boxShadow: [
              BoxShadow(
                color: Color(0x1F102A43),
                blurRadius: 18,
                offset: Offset(0, -4),
              ),
            ],
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _buildBody(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody() {
    if (state is NavigasiLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Column(
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text(
              'Mencari rute angkot terbaik...',
              style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 4),
            Text(
              'Menghitung kombinasi trayek, jarak jalan kaki, dan estimasi tarif',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ],
        ),
      );
    }

    if (state is NavigasiError) {
      final err = state as NavigasiError;
      return _MessageStatePanel(
        icon: Icons.error_outline_rounded,
        message: err.message,
        actionLabel: hasBothEndpoints ? 'Coba cari lagi' : null,
        onAction: hasBothEndpoints ? onRetrySearch : null,
      );
    }

    if (state is NavigasiEmpty) {
      final empty = state as NavigasiEmpty;
      return _MessageStatePanel(
        icon: Icons.route_outlined,
        message: empty.message,
        subtitle: 'Coba geser titik asal atau tujuan ke jalan yang dilalui angkot.',
      );
    }

    if (state is NavigasiSuccess) {
      final routes = (state as NavigasiSuccess).response.routes;
      if (routes.isEmpty) {
        return const _MessageStatePanel(
          icon: Icons.route_outlined,
          message: 'Belum ada rute yang tersedia.',
        );
      }
      return _buildRouteResults(routes);
    }

    return _buildInitialPanel();
  }

  Widget _buildInitialPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mau ke mana hari ini?',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Ketik lokasi dari Google Maps atau pilih langsung di peta.',
                    style: TextStyle(color: _muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            if (loadingLocation)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: onPickDestinationOnMap,
            style: OutlinedButton.styleFrom(
              foregroundColor: _blue,
              side: const BorderSide(color: _line),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(vertical: 11),
            ),
            icon: const Icon(Icons.add_location_alt_outlined, size: 18),
            label: const Text(
              'Pilih tujuan di peta',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'TUJUAN POPULER',
          style: TextStyle(
            color: _muted,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 8),
        ...kPopularDestinations.map(
          (dest) => InkWell(
            onTap: () => onSelectPopularDestination(dest),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 17,
                    backgroundColor: Color(0xFFEFF6FF),
                    child: Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: _blue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dest.name,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dest.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _muted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: _muted,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRouteResults(List<NavigasiRoute> routes) {
    final destTitle = destinationName.trim().isEmpty
        ? 'Tujuan Anda'
        : destinationName.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'PILIHAN PERJALANAN',
                    style: TextStyle(
                      color: _blue,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Rute ke $destTitle',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${routes.length} rute',
                style: const TextStyle(
                  color: _blue,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...List.generate(routes.length, (index) {
          final route = routes[index];
          final selected = index == selectedRouteIndex;

          return _RouteOptionCard(
            route: route,
            index: index,
            selected: selected,
            onTap: () => onSelectRoute(route, index),
          );
        }),
      ],
    );
  }
}

class _RouteOptionCard extends StatelessWidget {
  const _RouteOptionCard({
    required this.route,
    required this.index,
    required this.selected,
    required this.onTap,
  });

  final NavigasiRoute route;
  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isBest = index == 0;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFF5F9FF) : Colors.white,
          border: Border.all(
            color: selected
                ? NavigasiResultsSheet._blue
                : NavigasiResultsSheet._line,
            width: selected ? 1.6 : 1,
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isBest
                      ? Icons.auto_awesome_rounded
                      : Icons.alt_route_rounded,
                  size: 15,
                  color: selected
                      ? NavigasiResultsSheet._blue
                      : NavigasiResultsSheet._muted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _routeBadgeLabel(route, index),
                    style: TextStyle(
                      color: selected
                          ? NavigasiResultsSheet._blue
                          : NavigasiResultsSheet._ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (isBest)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? NavigasiResultsSheet._blue
                          : NavigasiResultsSheet._ink,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Terbaik',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else if (selected)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: NavigasiResultsSheet._blue,
                    size: 19,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '${route.totalDurationMin} menit',
                  style: const TextStyle(
                    color: NavigasiResultsSheet._ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _formatDistance(route.totalDistanceM),
                  style: const TextStyle(
                    color: NavigasiResultsSheet._muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  route.totalFareLabel,
                  style: const TextStyle(
                    color: NavigasiResultsSheet._blue,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _SegmentChipStrip(segments: route.segments),
            if (selected) ...[
              const Divider(height: 22, color: NavigasiResultsSheet._line),
              ...route.segments.map((seg) => _SegmentDetailRow(segment: seg)),
            ],
          ],
        ),
      ),
    );
  }

  String _routeBadgeLabel(NavigasiRoute route, int index) {
    if (index == 0) return 'Paling direkomendasikan';

    final angkotCount = route.segments.where((s) => s.isAngkot).length;
    final transfers = angkotCount > 0 ? angkotCount - 1 : 0;

    switch (route.variant) {
      case 'min_time':
        return 'Alternatif lebih cepat';
      case 'min_transfers':
        return transfers == 0 ? 'Langsung tanpa pindah' : 'Minim transit';
      case 'min_walking':
        return 'Minim jalan kaki';
      case 'direct_trayek':
      case 'fallback_direct':
        return transfers == 0
            ? 'Langsung (tanpa pindah)'
            : '$transfers kali transit';
      default:
        return transfers == 0
            ? 'Alternatif langsung'
            : 'Alternatif $transfers kali transit';
    }
  }
}

class _SegmentChipStrip extends StatelessWidget {
  const _SegmentChipStrip({required this.segments});

  final List<NavigasiSegment> segments;

  @override
  Widget build(BuildContext context) {
    final widgets = <Widget>[];

    for (var i = 0; i < segments.length; i++) {
      final seg = segments[i];
      if (i > 0) {
        widgets.add(
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 2),
            child: Icon(
              Icons.chevron_right_rounded,
              size: 15,
              color: NavigasiResultsSheet._muted,
            ),
          ),
        );
      }

      final color = seg.isWalking
          ? const Color(0xFF475569)
          : _parseTrayekColor(seg.trayekColor);

      widgets.add(
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: seg.isWalking
                ? const Color(0xFFF1F5F9)
                : color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
            border: seg.isWalking
                ? null
                : Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                seg.isWalking
                    ? Icons.directions_walk_rounded
                    : Icons.directions_bus_rounded,
                size: 13,
                color: color,
              ),
              const SizedBox(width: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(
                  seg.isWalking
                      ? 'Jalan ${seg.durationMin} mnt'
                      : (seg.trayekName?.isNotEmpty == true
                            ? seg.trayekName!
                            : 'Angkot'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: seg.isWalking
                        ? NavigasiResultsSheet._ink
                        : color,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Wrap(
      spacing: 4,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: widgets,
    );
  }
}

class _SegmentDetailRow extends StatelessWidget {
  const _SegmentDetailRow({required this.segment});

  final NavigasiSegment segment;

  @override
  Widget build(BuildContext context) {
    final isWalking = segment.isWalking;
    final color = isWalking
        ? const Color(0xFF64748B)
        : _parseTrayekColor(segment.trayekColor);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              isWalking
                  ? Icons.directions_walk_rounded
                  : Icons.directions_bus_rounded,
              color: color,
              size: 16,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  segment.instruction,
                  style: const TextStyle(
                    color: NavigasiResultsSheet._ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (segment.from.name.isNotEmpty ||
                    segment.to.name.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${segment.from.name} → ${segment.to.name}',
                    style: const TextStyle(
                      color: NavigasiResultsSheet._muted,
                      fontSize: 11,
                    ),
                  ),
                ],
                const SizedBox(height: 3),
                Text(
                  '${segment.durationMin} menit • ${_formatDistance(segment.distanceM)}'
                  '${segment.fareLabel == null ? '' : ' • ${segment.fareLabel}'}',
                  style: const TextStyle(
                    color: NavigasiResultsSheet._ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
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

class _MessageStatePanel extends StatelessWidget {
  const _MessageStatePanel({
    required this.icon,
    required this.message,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        children: [
          Icon(icon, color: NavigasiResultsSheet._blue, size: 34),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: NavigasiResultsSheet._ink,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: NavigasiResultsSheet._muted,
                fontSize: 12,
              ),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

Color _parseTrayekColor(String? value) {
  if (value == null || value.isEmpty) return NavigasiResultsSheet._blue;

  try {
    var hex = value.trim().replaceFirst('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return Color(int.parse(hex, radix: 16));
  } catch (_) {
    return NavigasiResultsSheet._blue;
  }
}

String _formatDistance(int meters) {
  if (meters < 1000) return '$meters m';
  return '${(meters / 1000).toStringAsFixed(1)} km';
}
