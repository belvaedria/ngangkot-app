import 'package:flutter/material.dart';

import '../../data/models/place_prediction.dart';
import '../../data/repositories/places_repository.dart';
import '../route_colors.dart';
import 'places_dropdown.dart';

enum NavigasiLocationField { origin, destination }

class NavigasiSearchCard extends StatelessWidget {
  const NavigasiSearchCard({
    super.key,
    required this.onBack,
    required this.originController,
    required this.destinationController,
    required this.originFocusNode,
    required this.destinationFocusNode,
    required this.activeField,
    required this.mapPickTarget,
    required this.showDropdown,
    required this.places,
    required this.isUsingCurrentLocation,
    required this.hasOriginText,
    this.loadingLocation = false,
    required this.hasDestinationText,
    required this.onOriginChanged,
    required this.onDestinationChanged,
    required this.onClearOrigin,
    required this.onClearDestination,
    required this.onToggleMapPickOrigin,
    required this.onToggleMapPickDestination,
    required this.onCancelMapPick,
    required this.onSelectPrediction,
    required this.onUseCurrentLocation,
  });

  final VoidCallback onBack;
  final TextEditingController originController;
  final TextEditingController destinationController;
  final FocusNode originFocusNode;
  final FocusNode destinationFocusNode;
  final NavigasiLocationField? activeField;
  final NavigasiLocationField? mapPickTarget;
  final bool showDropdown;
  final PlacesRepository places;
  final bool isUsingCurrentLocation;
  final bool hasOriginText;
  final bool loadingLocation;
  final bool hasDestinationText;
  final ValueChanged<String> onOriginChanged;
  final ValueChanged<String> onDestinationChanged;
  final VoidCallback onClearOrigin;
  final VoidCallback onClearDestination;
  final VoidCallback onToggleMapPickOrigin;
  final VoidCallback onToggleMapPickDestination;
  final VoidCallback onCancelMapPick;
  final ValueChanged<PlacePrediction> onSelectPrediction;
  final VoidCallback onUseCurrentLocation;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TextFieldTapRegion(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(6, 10, 10, 10),
              decoration: BoxDecoration(
                color: colors.mapControl,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: colors.routeBorder.withValues(alpha: 0.85),
                ),
                boxShadow: [
                  BoxShadow(
                    color: colors.shadow.withValues(
                      alpha: colors.isDark ? 0.35 : 0.10,
                    ),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Kembali',
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: colors.routeText,
                  ),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _LocationInputRow(
                          label: 'Lokasi awal',
                          hintText: 'Ketik lokasi awal atau pilih di peta',
                          controller: originController,
                          focusNode: originFocusNode,
                          leading: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: colors.routeAccent.withValues(alpha: 0.18),
                              border: Border.all(
                                color: colors.routeAccent,
                                width: 3,
                              ),
                            ),
                          ),
                          isActiveField:
                              activeField == NavigasiLocationField.origin,
                          isMapPicking:
                              mapPickTarget == NavigasiLocationField.origin,
                          hasText: hasOriginText,
                          loading: loadingLocation,
                          onChanged: onOriginChanged,
                          onClear: onClearOrigin,
                          onMapPickTap: onUseCurrentLocation,
                          isGpsButton: true,
                          showMapButton: false,
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 28),
                          child: Divider(height: 10, color: colors.routeBorder),
                        ),
                        _LocationInputRow(
                          label: 'Tujuan',
                          hintText: 'Cari lokasi tujuan',
                          controller: destinationController,
                          focusNode: destinationFocusNode,
                          leading: Icon(
                            Icons.location_on_rounded,
                            size: 18,
                            color: colors.destinationPin,
                          ),
                          isActiveField:
                              activeField == NavigasiLocationField.destination,
                          isMapPicking:
                              mapPickTarget ==
                              NavigasiLocationField.destination,
                          hasText: hasDestinationText,
                          onChanged: onDestinationChanged,
                          onClear: onClearDestination,
                          onMapPickTap: onToggleMapPickDestination,
                          showMapButton: false,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (mapPickTarget == null && activeField != null) ...[
              const SizedBox(height: 10),
              Center(
                child: Material(
                  color: colors.routeAccent,
                  elevation: 4,
                  borderRadius: BorderRadius.circular(30),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(30),
                    onTap: activeField == NavigasiLocationField.origin
                        ? onToggleMapPickOrigin
                        : onToggleMapPickDestination,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.map_outlined,
                            size: 18,
                            color: colors.onRouteAccent,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Pilih di peta',
                            style: TextStyle(
                              color: colors.onRouteAccent,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
            if (showDropdown) ...[
              const SizedBox(height: 8),
              PlacesDropdown(
                key: ValueKey(activeField),
                places: places,
                query: activeField == NavigasiLocationField.origin
                    ? originController.text
                    : destinationController.text,
                onSelect: onSelectPrediction,
                onUseCurrentLocation:
                    activeField == NavigasiLocationField.origin &&
                        !isUsingCurrentLocation
                    ? onUseCurrentLocation
                    : null,
              ),
            ] else if (mapPickTarget != null) ...[
              const SizedBox(height: 8),
              _MapPickBanner(target: mapPickTarget!, onCancel: onCancelMapPick),
            ],
          ],
        ),
      ),
    );
  }
}

class _LocationInputRow extends StatelessWidget {
  const _LocationInputRow({
    required this.label,
    required this.hintText,
    required this.controller,
    required this.focusNode,
    required this.leading,
    required this.isActiveField,
    required this.isMapPicking,
    required this.hasText,
    required this.onChanged,
    required this.onClear,
    required this.onMapPickTap,
    this.showMapButton = true,
    this.isGpsButton = false,
    this.loading = false,
  });

  final String label;
  final String hintText;
  final TextEditingController controller;
  final FocusNode focusNode;
  final Widget leading;
  final bool isActiveField;
  final bool isMapPicking;
  final bool hasText;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final VoidCallback onMapPickTap;
  final bool showMapButton;
  final bool isGpsButton;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        SizedBox(width: 22, child: Center(child: leading)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: colors.routeHint,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 1),
              TextField(
                controller: controller,
                focusNode: focusNode,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: hintText,
                  hintStyle: TextStyle(
                    color: colors.routeHint,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 2),
                ),
                style: TextStyle(
                  color: isMapPicking ? colors.routeAccent : colors.routeText,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        if (loading)
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        if (isActiveField && hasText)
          IconButton(
            tooltip: 'Hapus teks',
            visualDensity: VisualDensity.compact,
            onPressed: () {
              onClear();
              focusNode.requestFocus();
            },
            icon: Icon(Icons.close_rounded, size: 18, color: colors.routeHint),
          ),
        if (showMapButton)
          IconButton(
            tooltip: isGpsButton
                ? 'Gunakan lokasi perangkat'
                : 'Pilih lokasi di peta',
            visualDensity: VisualDensity.compact,
            onPressed: onMapPickTap,
            icon: Icon(
              isGpsButton ? Icons.my_location_rounded : Icons.map_outlined,
              size: 20,
              color: colors.routeAccent,
            ),
          ),
      ],
    );
  }
}

class _MapPickBanner extends StatelessWidget {
  const _MapPickBanner({required this.target, required this.onCancel});

  final NavigasiLocationField target;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = colors.isDark ? colors.onPrimaryContainer : Colors.white;
    final label = target == NavigasiLocationField.origin
        ? 'Lokasi Awal'
        : 'Tujuan';

    return Material(
      color: colors.isDark ? colors.primaryContainer : colors.routeText,
      borderRadius: BorderRadius.circular(14),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Row(
          children: [
            Icon(Icons.touch_app_rounded, size: 18, color: foreground),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                'Ketuk peta untuk menentukan $label',
                style: TextStyle(
                  color: foreground,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton(
              onPressed: onCancel,
              style: TextButton.styleFrom(
                foregroundColor: colors.isDark
                    ? colors.onPrimaryContainer
                    : const Color(0xFF93C5FD),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Batal',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
