import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../../data/models/navigasi_response.dart';
import '../../data/models/navigasi_segment.dart';
import '../../data/models/place_prediction.dart';
import '../../data/models/popular_destinations.dart';
import '../bloc/navigasi_state.dart';
import '../route_colors.dart';
import 'saved_places_panel.dart';

class NavigasiResultsSheet extends StatelessWidget {
  const NavigasiResultsSheet({
    super.key,
    required this.controller,
    required this.state,
    required this.hasBothEndpoints,
    this.unresolvedDestination,
    this.resolvingDestination = false,
    required this.destinationName,
    required this.selectedRouteIndex,
    required this.onSelectRoute,
    required this.onSelectDestination,
    required this.bookmark,
    required this.showSavedPlaces,
    required this.onPickDestinationOnMap,
    required this.onRetrySearch,
  });

  static double initialSize({
    required bool hasBothEndpoints,
    required bool showSavedPlaces,
  }) {
    if (hasBothEndpoints) return 0.44;
    return showSavedPlaces ? 0.40 : 0.30;
  }

  final DraggableScrollableController controller;
  final NavigasiState state;
  final bool hasBothEndpoints;
  final PlaceById? unresolvedDestination;
  final bool resolvingDestination;
  final String destinationName;
  final Widget bookmark;
  final bool showSavedPlaces;
  final int selectedRouteIndex;
  final void Function(NavigasiRoute route, int index) onSelectRoute;
  final ValueChanged<PlaceSelection> onSelectDestination;
  final VoidCallback onPickDestinationOnMap;
  final VoidCallback onRetrySearch;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isResultPhase = hasBothEndpoints;
    final initialPanelSize = initialSize(
      hasBothEndpoints: hasBothEndpoints,
      showSavedPlaces: showSavedPlaces,
    );

    return DraggableScrollableSheet(
      controller: controller,
      initialChildSize: initialPanelSize,
      minChildSize: isResultPhase ? 0.16 : 0.13,
      maxChildSize: isResultPhase ? 0.85 : 0.62,
      snap: true,
      snapSizes: isResultPhase
          ? [0.16, initialPanelSize, 0.85]
          : [0.13, initialPanelSize, 0.62],
      builder: (context, scrollController) {
        return PointerInterceptor(
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: colors.routePanel,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(25),
              ),
              boxShadow: const [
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
                      color: colors.sheetHandle,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _buildBody(context),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context) {
    if (!hasBothEndpoints) return _buildInitialPanel(context);
    if (state is NavigasiLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text(
              'Mencari rute angkot terbaik...',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Menghitung kombinasi trayek, jarak jalan kaki, dan estimasi tarif',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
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
      return Column(
        children: [
          Align(alignment: Alignment.centerRight, child: bookmark),
          _MessageStatePanel(
            icon: Icons.route_outlined,
            message: empty.message,
            subtitle: 'Coba geser titik asal atau tujuan ke jalan yang dilalui angkot.',
          ),
        ],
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
      return _buildRouteResults(context, routes);
    }

    return _buildInitialPanel(context);
  }

  Widget _buildInitialPanel(BuildContext context) {
    final pending = unresolvedDestination;
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          pending == null
              ? 'Mau ke mana hari ini?'
              : resolvingDestination
              ? 'Mencari titik tujuan…'
              : 'Titik tujuan belum ditemukan',
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          pending?.formattedAddress ??
              'Gunakan tombol Pilih di peta untuk menentukan lokasi.',
          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
        ),
        if (pending != null && !resolvingDestination)
          Wrap(
            spacing: 8,
            children: [
              FilledButton.tonal(
                onPressed: () => onSelectDestination(pending),
                child: const Text('Coba lagi'),
              ),
              TextButton.icon(
                onPressed: onPickDestinationOnMap,
                icon: const Icon(Icons.map_outlined),
                label: const Text('Pilih di peta'),
              ),
            ],
          ),
        if (showSavedPlaces) ...[
          const SizedBox(height: 12),
          SavedPlacesPanel(onSelect: onSelectDestination, compact: true),
        ],
        const SizedBox(height: 16),
        Text(
          'TUJUAN POPULER',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 8),
        ...kPopularDestinations.map(
          (dest) => InkWell(
            onTap: () => onSelectDestination(dest),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: colors.routeIconBackground,
                    child: Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: colors.isDark
                          ? colors.onPrimaryContainer
                          : colors.routeAccent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dest.name,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dest.formattedAddress,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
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

  Widget _buildRouteResults(BuildContext context, List<NavigasiRoute> routes) {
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
                  Text(
                    'PILIHAN PERJALANAN',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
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
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            bookmark,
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
    final colors = Theme.of(context).colorScheme;
    final card = colors.isDark ? colors.surfaceContainer : colors.surface;
    final background = selected
        ? Color.alphaBlend(
            colors.primary.withValues(alpha: colors.isDark ? 0.12 : 0.05),
            colors.routePanel,
          )
        : card;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: background,
          border: Border.all(
            color: selected ? colors.routeAccent : colors.outlineVariant,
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
                  isBest ? Icons.auto_awesome_rounded : Icons.alt_route_rounded,
                  size: 15,
                  color: selected
                      ? colors.routeAccent
                      : colors.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _routeBadgeLabel(route, index),
                    style: TextStyle(
                      color: selected ? colors.routeAccent : colors.routeText,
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
                          ? colors.routeAccent
                          : colors.isDark
                          ? colors.secondaryContainer
                          : colors.routeText,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Terbaik',
                      style: TextStyle(
                        color: selected
                            ? colors.onRouteAccent
                            : colors.isDark
                            ? colors.onSecondaryContainer
                            : Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else if (selected)
                  Icon(
                    Icons.check_circle_rounded,
                    color: colors.primary,
                    size: 19,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${route.totalDurationMin} menit',
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        _formatDistance(route.totalDistanceM),
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  route.totalFareLabel,
                  style: TextStyle(
                    color: colors.primary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _SegmentChipStrip(segments: route.segments, background: background),
            if (selected) ...[
              const Divider(height: 22),
              ...route.segments.map(
                (seg) =>
                    _SegmentDetailRow(segment: seg, background: background),
              ),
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
  const _SegmentChipStrip({required this.segments, required this.background});

  final Color background;

  final List<NavigasiSegment> segments;

  @override
  Widget build(BuildContext context) {
    final widgets = <Widget>[];

    for (var i = 0; i < segments.length; i++) {
      final seg = segments[i];
      if (i > 0) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Icon(
              Icons.chevron_right_rounded,
              size: 15,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        );
      }

      final palette = _segmentColors(context, seg, background);

      widgets.add(
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: palette.fill,
            borderRadius: BorderRadius.circular(10),
            border: seg.isWalking
                ? null
                : Border.all(color: palette.ink.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                seg.isWalking
                    ? Icons.directions_walk_rounded
                    : Icons.directions_bus_rounded,
                size: 13,
                color: palette.ink,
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
                    color: palette.ink,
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
  const _SegmentDetailRow({required this.segment, required this.background});

  final Color background;

  final NavigasiSegment segment;

  @override
  Widget build(BuildContext context) {
    final isWalking = segment.isWalking;
    final palette = _segmentColors(context, segment, background);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: palette.fill,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              isWalking
                  ? Icons.directions_walk_rounded
                  : Icons.directions_bus_rounded,
              color: palette.ink,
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
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (segment.from.name.isNotEmpty ||
                    segment.to.name.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${segment.from.name} → ${segment.to.name}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                ],
                const SizedBox(height: 3),
                Text(
                  '${segment.durationMin} menit • ${_formatDistance(segment.distanceM)}'
                  '${segment.fareLabel == null ? '' : ' • ${segment.fareLabel}'}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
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
          Icon(
            icon,
            color: Theme.of(context).colorScheme.routeAccent,
            size: 34,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            FilledButton.tonal(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

({Color fill, Color ink}) _segmentColors(
  BuildContext context,
  NavigasiSegment segment,
  Color background,
) {
  final colors = Theme.of(context).colorScheme;
  if (segment.isWalking) {
    return (
      fill: colors.isDark
          ? colors.surfaceContainerHighest
          : const Color(0xFFF1F5F9),
      ink: colors.routeText,
    );
  }
  final route = trayekColor(segment.trayekColor);
  final fill = Color.alphaBlend(route.withValues(alpha: 0.12), background);
  return (fill: fill, ink: legibleTrayekColor(route, fill));
}

String _formatDistance(int meters) {
  if (meters < 1000) return '$meters m';
  return '${(meters / 1000).toStringAsFixed(1)} km';
}
